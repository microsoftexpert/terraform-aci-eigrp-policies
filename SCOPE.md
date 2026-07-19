# SCOPE.md — terraform-aci-eigrp-policies

## Design intent

This module manages a tenant's **EIGRP address family context** policy — the tenant-scoped template of
per-address-family EIGRP process tuning (active-route timer, administrative distances, maximum equal-cost
paths, metric style) — together with the relationship object that binds a VRF's EIGRP address family to
that policy. `aci_eigrp_address_family_context` (class `eigrpCtxAfPol`) is this module's keystone, created
directly under the tenant; `aci_relation_from_vrf_to_eigrp_address_family_context` (class
`fvRsCtxToEigrpCtxAfPol`) is authored from the VRF side of the relationship but is managed here because it
exists only to connect a sibling module's VRF to this module's own policy by name. Bundling the two keeps a
tenant's EIGRP tuning surface and its VRF bindings reviewable as one coherent unit.

## In scope

- `aci_eigrp_address_family_context.this` — the EIGRP address family context policy (single keystone),
  including its per-address-family timers/distances and the metadata tail.
- `aci_relation_from_vrf_to_eigrp_address_family_context.this` — bindings of a VRF's EIGRP address family to
  this tenant's policy, created with `for_each` over a typed `vrf_eigrp_relations` map keyed by a stable
  natural key.

## Out of scope / consumed by DN

- The parent tenant (`tenant_dn`) — owned by `terraform-aci-tenant`, consumed as the keystone's `parent_dn`.
- The VRF referenced by each `vrf_eigrp_relations` entry (`vrf_dn`) — owned by `terraform-aci-vrf` and consumed
  by DN as the relation's `parent_dn`.
- Any L3Out or interface-level EIGRP configuration that references this policy or the bound VRF address
  family — owned by `terraform-aci-l3-outside` and its EIGRP interface-profile siblings, not by this module.

## Consumes

| Input | Type | Source module |
|---|---|---|
| `tenant_dn` | string (DN) | terraform-aci-tenant |
| `eigrp_address_family_context` | object({...}) | caller (name + per-address-family timers/distances + metadata) |
| `vrf_eigrp_relations` | map(object({ vrf_dn, address_family, eigrp_address_family_context_name, annotation, annotations, tags })) | caller; `vrf_dn` sourced from terraform-aci-vrf |

## 🔑 Required APIC Roles & Privileges

- Role `tenant-admin` (or a custom role with **tenant-networking** / **tenant-protocol-policies** write
  privilege) scoped to the tenant's security domain, to create/modify the EIGRP address family context
  policy.
- **Write** on the target VRF's security domain to create the
  `aci_relation_from_vrf_to_eigrp_address_family_context` binding (it is created under the VRF's DN).
- **Read** on any VRF referenced by `vrf_eigrp_relations`.

## Cisco ACI Prerequisites

- A reachable APIC (`ACI_URL`) with the provider configured and authenticated by the caller (never in this
  module); in production, `insecure = false` with proper CA trust.
- The parent tenant exists.
- Any VRF referenced by `vrf_eigrp_relations` exists (or is created in the same apply) so the provider's DN
  validation passes on the relation's `parent_dn`.
- An EIGRP address family context policy named by `vrf_eigrp_relations[*].eigrp_address_family_context_name`
  exists in the same tenant — either this module's own `eigrp_address_family_context` or another instance of
  this module in the same tenant.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | EIGRP address family context DN (`uni/tn-{name}/eigrpCtxAfP-{name}`) | `vrf_eigrp_relations` entries (policy binding, by name); audits |
| `name` | EIGRP address family context policy name | composition / audit |
| `vrf_eigrp_relation_dns` | Map of `vrf_eigrp_relations` key → relation DN (`fvRsCtxToEigrpCtxAfPol`) | audits / downstream reference |

## Provider gotchas

- `aci_eigrp_address_family_context` and `aci_relation_from_vrf_to_eigrp_address_family_context` are both
  confirmed, against the live provider schema, to expose the current `parent_dn` attribute (the tenant DN
  for the keystone, the VRF DN for the relation) — no deprecated `tenant_dn` resource attribute exists on
  either, so `parent_dn` is correctly used throughout.
- Both resources expose typed, set-nested `annotations` / `tags` attributes; this module accepts them as
  ergonomic `{key = value}` maps and converts each to the provider's `[{key, value}]` list shape, left `null`
  when empty so the module never fights provider-computed state.
- `name` is immutable (force-new) on the EIGRP address family context — a rename replaces the policy.
- `metric_style` is a closed enum confirmed live against the provider validator: `narrow` or `wide`.
  `address_family` on the relation resource is likewise a closed enum: `ipv4-ucast` or `ipv6-ucast`.
- `active_interval`, `external_distance`, `internal_distance`, and `maximum_path_limit` are plain strings in
  the live schema with no client-side range validator — the provider accepts any string and defers range
  enforcement to APIC at apply time. This module leaves them `null` (the provider's own computed default)
  when unset rather than asserting an unverified numeric range.
- The relation resource carries no `name` argument of its own — its identity is the tuple of parent VRF,
  address family, and the referenced policy name, reflected in its DN.
- `validate_relation_dn` (provider default `true`) fails apply if `vrf_eigrp_relations[*].vrf_dn` does not
  exist, or if `eigrp_address_family_context_name` does not resolve to a real policy in the tenant — fix the
  missing parent rather than disabling validation.

## Design decisions

- Per this module suite's aggregation convention, the module bundles the tenant's EIGRP address family
  context policy and the VRF-binding relationship object as one reviewable unit even though the underlying
  ACI objects are not a strict DN parent/child pair; the policy is treated as the keystone `this` and the
  relation is a `for_each` collection keyed by a stable natural key — never `count`.
- Per this suite's secure-by-default convention, the minimal call leaves every timer and distance at the
  provider's own computed default (`null`) — nothing permissive is introduced by omission.
- Per this suite's type-is-the-contract convention, the closed enums (`metric_style`, `address_family`) are
  validated at plan time against values confirmed live against the provider; numeric-looking fields with no
  confirmed client-side range are left unvalidated rather than asserting an invented constraint.
- Per this suite's scope convention, the keystone takes the tenant's DN as `tenant_dn` and the relation takes
  the VRF's DN as `vrf_dn`, both wired to each resource's current `parent_dn` attribute — never a fabricated
  or deprecated `tenant_dn` resource attribute on either resource.
