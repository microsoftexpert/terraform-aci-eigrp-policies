# 💙 Cisco ACI **EIGRP Address Family Context** Terraform Module

> Manage a Cisco ACI tenant's **EIGRP address family context** policy (class `eigrpCtxAfPol`, DN `uni/tn-{name}/eigrpCtxAfP-{name}`) and its VRF binding (class `fvRsCtxToEigrpCtxAfPol`) as a typed, secure-by-default building block targeting `CiscoDevNet/aci ~> 2.20`.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.3.0-7B42BC?logo=terraform&logoColor=white)
![Provider](https://img.shields.io/badge/CiscoDevNet%2Faci-~%3E%202.20-00BCEB?logo=cisco&logoColor=white)
![Module Version](https://img.shields.io/badge/module-v1.0.0-1F6FEB)
![Type](https://img.shields.io/badge/type-aggregation-8957E5)
![Resources](https://img.shields.io/badge/resources-2-2E7D32)

## 🧩 Overview

This module manages a tenant's EIGRP address family context policy and its VRF binding as one coherent,
secure-by-default unit:

- 🧮 **The EIGRP address family context** (`aci_eigrp_address_family_context.this`) — a tenant-scoped
  template of per-address-family EIGRP process tuning: the active-route timer, administrative distances for
  internal/external routes, the maximum number of equal-cost paths, and the metric calculation style.
- 🔗 **The VRF binding** (`aci_relation_from_vrf_to_eigrp_address_family_context.this`) — one or more
  bindings of a VRF's EIGRP address family (`ipv4-ucast` / `ipv6-ucast`) to this policy, authored from the
  VRF side of the relationship but managed here because each binding references this module's own policy by
  name.
- 🏷️ **The ACI metadata tail** — `annotation` (preserved as `orchestrator:terraform`), `name_alias`,
  `description`, `owner_key` / `owner_tag`, and the `annotations` / `tags` key-value lists on the keystone.
- 🔑 **Scope, not credentials** — the policy takes the parent tenant's DN as `tenant_dn`; each binding takes
  its VRF's DN directly. Authentication and the APIC URL are the caller's provider concern.

> 💡 **Why it matters:** EIGRP process tuning is per-tenant, per-address-family policy that only takes
> effect once bound to a VRF. Managing the policy and its VRF bindings together means a change to timers or
> distances and the bindings that depend on them land in the same, reviewable unit — never applied
> half-wired.

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support
in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules
actively maintained and continually improving. Thank you for being part of the community!

## 🗺️ Where this fits in the family

```mermaid
graph LR
  apic["Cisco APIC fabric (provider auth, out of band)"]:::ext
  tenant["terraform-aci-tenant"]:::sib
  vrf["terraform-aci-vrf"]:::sib
  eigrp["terraform-aci-eigrp-policies (this module)"]:::this
  fv["aci_eigrp_address_family_context - class eigrpCtxAfPol - DN uni/tn-{name}/eigrpCtxAfP-{name}"]:::keystone
  ospf["terraform-aci-ospf-policies"]:::sib
  bgp["terraform-aci-bgp-policies"]:::sib
  l3out["terraform-aci-l3-outside"]:::sib

  apic -->|"provider configured by caller"| eigrp
  tenant -->|"tenant_dn"| eigrp
  eigrp -->|"manages"| fv
  vrf -->|"vrf_eigrp_relations[*].vrf_dn"| eigrp
  eigrp -.->|"binds VRF EIGRP address family"| vrf
  eigrp -.->|"referenced alongside"| ospf
  eigrp -.->|"referenced alongside"| bgp
  eigrp -.->|"consumed by name from"| l3out

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef keystone fill:#0D274D,color:#fff,stroke:#0D274D;
  classDef sib fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef ext fill:#eeeeff,color:#333,stroke:#9999ff;
```

The EIGRP address family context is a tenant-scoped protocol policy, a DN sibling of the VRF it tunes — not
a DN child. This module takes the tenant's DN as `tenant_dn` and each target VRF's DN directly inside
`vrf_eigrp_relations`, and emits the policy's `id` for reference by name from L3Out EIGRP configuration owned
by other modules.

## 🧬 What this module builds

```mermaid
graph TD
  tdn["tenant_dn (required)"]:::in
  afc["eigrp_address_family_context (name + timers/distances + metadata)"]:::in
  rel["vrf_eigrp_relations (map: vrf_dn, address_family, eigrp_address_family_context_name)"]:::in
  this["aci_eigrp_address_family_context.this (keystone, eigrpCtxAfPol)"]:::this
  bind["aci_relation_from_vrf_to_eigrp_address_family_context.this (for_each, fvRsCtxToEigrpCtxAfPol)"]:::this
  oid["output: id (DN uni/tn-{name}/eigrpCtxAfP-{name})"]:::out
  onm["output: name"]:::out
  orel["output: vrf_eigrp_relation_dns (map)"]:::out

  tdn --> this
  afc --> this
  rel --> bind
  this --> oid
  this --> onm
  bind --> orel

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef in fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef out fill:#eeeeff,color:#333,stroke:#9999ff;
```

**Resource inventory**

| Resource | Name | Cardinality | Role |
|---|---|---|---|
| `aci_eigrp_address_family_context` | `this` | 1 (keystone) | The EIGRP address family context policy (`eigrpCtxAfPol`). |
| `aci_relation_from_vrf_to_eigrp_address_family_context` | `this` | 0..n (`for_each`) | Bindings of a VRF's EIGRP address family to the keystone policy (`fvRsCtxToEigrpCtxAfPol`). |

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.3.0` (uses `optional()` object defaults) |
| Provider | `CiscoDevNet/aci ~> 2.20` |
| Provider block | **None in this module** — the caller configures and authenticates the provider (username/password, X.509 signature, or login domain) out of band. |
| Scope | The keystone takes the tenant's DN as `tenant_dn`; each `vrf_eigrp_relations` entry takes its VRF's DN directly as `vrf_dn`. |

**Schema notes that bite** (verified against the live provider schema):

- ℹ️ **Both resources expose the current `parent_dn` attribute** — confirmed live, with no deprecated
  `tenant_dn` resource attribute on either. The keystone's `parent_dn` is the tenant DN; the relation's
  `parent_dn` is the VRF DN.
- ⚠️ **`metric_style` and `address_family` are closed enums**, confirmed against the live provider validator:
  `metric_style` accepts `narrow` or `wide`; `address_family` accepts `ipv4-ucast` or `ipv6-ucast`. Any other
  value fails at `terraform validate` time via this module's own `validation {}` blocks, before it ever
  reaches the provider.
- ℹ️ **Numeric-looking fields are provider-side strings with no client-side range check.**
  `active_interval`, `external_distance`, `internal_distance`, and `maximum_path_limit` are plain strings in
  the live schema; the provider does not enforce a numeric range client-side, so this module leaves them
  `null` (the provider's own computed default) rather than asserting an unverified range. Malformed values
  surface as an APIC-side error at apply.
- ℹ️ **The relation resource has no `name` argument.** `aci_relation_from_vrf_to_eigrp_address_family_context`
  is identified by the tuple of its parent VRF, the address family, and the referenced policy name — reflected
  directly in its DN — not by a `name` attribute of its own.
- 🔒 **`eigrp_address_family_context.name` is immutable.** Changing it forces replacement of the policy;
  any `vrf_eigrp_relations` entries still pointing at the old name will fail DN validation until updated.
- ℹ️ **`annotations` / `tags` are typed, set-nested attributes** on both resources — assigned with `=`, not
  as HCL `block {}` stanzas. This module accepts them as ergonomic `{key = value}` maps and converts each to
  the provider's `[{key, value}]` shape, left `null` when empty.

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

## 📁 Module Structure

```
terraform-aci-eigrp-policies/
├── providers.tf     # terraform{} + required_providers (aci ~> 2.20); no provider block
├── variables.tf     # tenant_dn, eigrp_address_family_context, vrf_eigrp_relations — typed, secure defaults
├── main.tf          # aci_eigrp_address_family_context.this (keystone) + relation for_each
├── outputs.tf       # id (the DN) first, then name, then vrf_eigrp_relation_dns
├── README.md        # this document
├── SCOPE.md         # cross-module contract (scope, consumes/emits, roles, prerequisites)
├── LICENSE          # MIT
└── .gitignore       # canonical library ignore set
```

## ⚙️ Quick Start

```hcl
# The caller configures the provider (authentication is out of band).
provider "aci" {
  # username / password, or private_key + cert_name for signature auth;
  # url = "https://apic.example.com"; set insecure = false in production.
}

module "eigrp_policies" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-eigrp-policies.git?ref=v1.0.0"

  tenant_dn = module.tenant.id

  eigrp_address_family_context = {
    name = "core-eigrp-af"
  }
}
```

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Typical source |
|---|---|---|
| `tenant_dn` | string (DN) | `terraform-aci-tenant` |
| `eigrp_address_family_context` | `object({...})` | caller |
| `vrf_eigrp_relations` | `map(object({...}))` | caller; `vrf_dn` from `terraform-aci-vrf` |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | EIGRP address family context DN (`uni/tn-{name}/eigrpCtxAfP-{name}`) | `vrf_eigrp_relations` entries (policy binding, by name); audits |
| `name` | EIGRP address family context policy name | composition / audit |
| `vrf_eigrp_relation_dns` | Map of `vrf_eigrp_relations` key → relation DN (`fvRsCtxToEigrpCtxAfPol`) | audits / downstream reference |

## 📚 Example Library

<details><summary><strong>1 · Minimal — a policy with secure defaults</strong></summary>

```hcl
module "eigrp_policies" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-eigrp-policies.git?ref=v1.0.0"

  tenant_dn = module.tenant.id

  eigrp_address_family_context = {
    name = "core-eigrp-af"
  }
}
```

> 💡 The minimal call creates only the policy, with every timer and distance left at the provider's own
> computed default. `annotation` is preserved as `orchestrator:terraform`.
</details>

<details><summary><strong>2 · Custom active-route timer and distances</strong></summary>

```hcl
module "eigrp_policies" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-eigrp-policies.git?ref=v1.0.0"

  tenant_dn = module.tenant.id

  eigrp_address_family_context = {
    name               = "core-eigrp-af"
    active_interval    = "3"
    internal_distance  = "90"
    external_distance  = "170"
  }
}
```

> ℹ️ These values match the provider's own defaults; set them explicitly when the intent is to pin the
> value against future provider default changes, or to document the operating parameters.
</details>

<details><summary><strong>3 · Wide metric style</strong></summary>

```hcl
module "eigrp_policies" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-eigrp-policies.git?ref=v1.0.0"

  tenant_dn = module.tenant.id

  eigrp_address_family_context = {
    name         = "core-eigrp-af"
    metric_style = "wide"
  }
}
```

> ⚠️ `metric_style` must match across every EIGRP-speaking peer sharing this address family — a mismatch
> prevents adjacency. Confirm the fabric-wide metric style before switching from `narrow` to `wide`.
</details>

<details><summary><strong>4 · Limiting equal-cost paths</strong></summary>

```hcl
module "eigrp_policies" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-eigrp-policies.git?ref=v1.0.0"

  tenant_dn = module.tenant.id

  eigrp_address_family_context = {
    name                = "core-eigrp-af"
    maximum_path_limit = "4"
  }
}
```

</details>

<details><summary><strong>5 · Description and GUI alias</strong></summary>

```hcl
module "eigrp_policies" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-eigrp-policies.git?ref=v1.0.0"

  tenant_dn = module.tenant.id

  eigrp_address_family_context = {
    name        = "core-eigrp-af"
    name_alias  = "Core EIGRP AF"
    description = "EIGRP tuning for the core VRF's IPv4 unicast address family"
  }
}
```

> ℹ️ `name_alias` is a display alias shown in the APIC GUI; `name` remains the immutable identity encoded in
> the DN.
</details>

<details><summary><strong>6 · User metadata via the annotations (tagAnnotation) list</strong></summary>

```hcl
module "eigrp_policies" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-eigrp-policies.git?ref=v1.0.0"

  tenant_dn = module.tenant.id

  eigrp_address_family_context = {
    name = "core-eigrp-af"
    annotations = {
      "cost-center" = "CC-4021"
      "owner"       = "network-platform"
    }
  }
}
```

</details>

<details><summary><strong>7 · Classification tags (tagTag) list</strong></summary>

```hcl
module "eigrp_policies" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-eigrp-policies.git?ref=v1.0.0"

  tenant_dn = module.tenant.id

  eigrp_address_family_context = {
    name = "core-eigrp-af"
    tags = {
      "tier" = "gold"
    }
  }
}
```

</details>

<details><summary><strong>8 · Ownership and correlation keys</strong></summary>

```hcl
module "eigrp_policies" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-eigrp-policies.git?ref=v1.0.0"

  tenant_dn = module.tenant.id

  eigrp_address_family_context = {
    name      = "core-eigrp-af"
    owner_key = "cmdb-8842"
    owner_tag = "provisioned-by-network-automation"
  }
}
```

</details>

<details><summary><strong>9 · Binding one VRF's IPv4 address family to the policy</strong></summary>

```hcl
module "eigrp_policies" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-eigrp-policies.git?ref=v1.0.0"

  tenant_dn = module.tenant.id

  eigrp_address_family_context = {
    name = "core-eigrp-af"
  }

  vrf_eigrp_relations = {
    "core-vrf-ipv4" = {
      vrf_dn                            = module.vrf.id
      address_family                     = "ipv4-ucast"
      eigrp_address_family_context_name = "core-eigrp-af"
    }
  }
}
```

> ⚠️ `eigrp_address_family_context_name` must match `eigrp_address_family_context.name` exactly and the VRF
> referenced by `vrf_dn` must exist — with `validate_relation_dn` at its provider default of `true`, a
> dangling reference fails at apply.
</details>

<details><summary><strong>10 · Binding both IPv4 and IPv6 address families</strong></summary>

```hcl
module "eigrp_policies" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-eigrp-policies.git?ref=v1.0.0"

  tenant_dn = module.tenant.id

  eigrp_address_family_context = {
    name = "core-eigrp-af"
  }

  vrf_eigrp_relations = {
    "core-vrf-ipv4" = {
      vrf_dn                            = module.vrf.id
      address_family                     = "ipv4-ucast"
      eigrp_address_family_context_name = "core-eigrp-af"
    }
    "core-vrf-ipv6" = {
      vrf_dn                            = module.vrf.id
      address_family                     = "ipv6-ucast"
      eigrp_address_family_context_name = "core-eigrp-af"
    }
  }
}
```

> 💡 Each address family on the same VRF is a distinct binding — key the map by `{vrf}-{address_family}` so
> both coexist without collision.
</details>

<details><summary><strong>11 · Binding multiple VRFs to one shared policy</strong></summary>

```hcl
module "eigrp_policies" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-eigrp-policies.git?ref=v1.0.0"

  tenant_dn = module.tenant.id

  eigrp_address_family_context = {
    name = "shared-eigrp-af"
  }

  vrf_eigrp_relations = {
    "core-vrf-ipv4"     = { vrf_dn = module.vrf_core.id, address_family = "ipv4-ucast", eigrp_address_family_context_name = "shared-eigrp-af" }
    "shared-vrf-ipv4"   = { vrf_dn = module.vrf_shared.id, address_family = "ipv4-ucast", eigrp_address_family_context_name = "shared-eigrp-af" }
  }
}
```

> ℹ️ One policy can tune EIGRP consistently across every VRF that binds to it — useful when the fabric team
> wants one set of timers/distances for all tenant VRFs.
</details>

<details><summary><strong>12 · Least-privilege operating model (documentation variant)</strong></summary>

```hcl
# Configure the provider with a login scoped to tenant-networking management —
# not a fabric-wide admin — for day-2 EIGRP policy changes.
provider "aci" {
  # username    = "svc-tenant-netops"   # a tenant-admin role, write-scoped to
  #                                      # this tenant's security domain
  # private_key = var.apic_private_key   # signature auth avoids login-rate limits
  # cert_name   = "terraform-cert"
  # url         = "https://apic.example.com"
  # insecure    = false
}

module "eigrp_policies" {
  source    = "git::https://github.com/microsoftexpert/terraform-aci-eigrp-policies.git?ref=v1.0.0"
  tenant_dn = module.tenant.id
  eigrp_address_family_context = { name = "core-eigrp-af" }
}
```

> 🔒 Prefer signature-based (X.509) auth for automation to avoid APIC login-rate thresholds.
</details>

<details><summary><strong>13 · Many EIGRP policies from one definition (caller-side for_each)</strong></summary>

```hcl
locals {
  eigrp_policies = {
    "core"   = { name = "core-eigrp-af" }
    "branch" = { name = "branch-eigrp-af", maximum_path_limit = "4" }
  }
}

module "eigrp_policies" {
  source   = "git::https://github.com/microsoftexpert/terraform-aci-eigrp-policies.git?ref=v1.0.0"
  for_each = local.eigrp_policies

  tenant_dn                     = module.tenant.id
  eigrp_address_family_context = each.value
}

output "eigrp_policy_dns" {
  value = { for k, m in module.eigrp_policies : k => m.id }
}
```

> 💡 Instantiate the module with `for_each` to manage a fleet of EIGRP policies from a single, auditable map.
</details>

<details><summary><strong>14 · Reading outputs for downstream wiring</strong></summary>

```hcl
module "eigrp_policies" {
  source    = "git::https://github.com/microsoftexpert/terraform-aci-eigrp-policies.git?ref=v1.0.0"
  tenant_dn = module.tenant.id
  eigrp_address_family_context = { name = "core-eigrp-af" }

  vrf_eigrp_relations = {
    "core-vrf-ipv4" = { vrf_dn = module.vrf.id, address_family = "ipv4-ucast", eigrp_address_family_context_name = "core-eigrp-af" }
  }
}

output "eigrp_policy_dn"      { value = module.eigrp_policies.id }
output "eigrp_relation_dns"   { value = module.eigrp_policies.vrf_eigrp_relation_dns }
```

</details>

<details><summary><strong>15 · 🏗️ End-to-end composition — tenant → VRF → EIGRP policy → bridge domain</strong></summary>

```hcl
provider "aci" {
  # configured + authenticated by the caller; insecure = false in production
}

# 1) The keystone tenant — the root everything nests under.
module "tenant" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-tenant.git?ref=v1.0.0"
  tenant = { name = "core-prod", description = "Core production tenant" }
}

# 2) A VRF in the tenant.
module "vrf" {
  source    = "git::https://github.com/microsoftexpert/terraform-aci-vrf.git?ref=v1.0.0"
  tenant_dn = module.tenant.id
  vrf       = { name = "core-vrf" }
}

# 3) An EIGRP address family context policy, bound to the VRF's IPv4 unicast family.
module "eigrp_policies" {
  source    = "git::https://github.com/microsoftexpert/terraform-aci-eigrp-policies.git?ref=v1.0.0"
  tenant_dn = module.tenant.id

  eigrp_address_family_context = {
    name = "core-eigrp-af"
  }

  vrf_eigrp_relations = {
    "core-vrf-ipv4" = {
      vrf_dn                            = module.vrf.id
      address_family                     = "ipv4-ucast"
      eigrp_address_family_context_name = "core-eigrp-af"
    }
  }
}

# 4) A bridge domain bound to the same VRF, carrying EIGRP-reachable subnets.
module "bd" {
  source        = "git::https://github.com/microsoftexpert/terraform-aci-bridge-domain.git?ref=v1.0.0"
  tenant_dn     = module.tenant.id
  bridge_domain = { name = "app-bd", relation_to_vrf = { vrf_name = "core-vrf" } }
  subnets       = { "10.0.1.1/24" = { ip = "10.0.1.1/24" } }
}

output "eigrp_policy_dn" { value = module.eigrp_policies.id }
```

> 🏗️ One tenant and VRF in; a tuned, bound EIGRP address family and a routed bridge domain out. The VRF's
> DN flows into both the EIGRP binding and the bridge domain's relation — the VRF is the shared anchor for a
> tenant's routing and forwarding policy.
</details>

## 📥 Inputs

| Name | Type | Required | Default | Description |
|---|---|:--:|---|---|
| `tenant_dn` | `string` | ✅ | — | DN of the parent tenant (`uni/tn-{name}`). |
| `eigrp_address_family_context` | `object({...})` | ✅ | — | The EIGRP address family context policy: `name` (required, immutable) plus timers/distances and the metadata tail. |
| `vrf_eigrp_relations` | `map(object({...}))` | ➖ | `{}` | Bindings of a VRF's EIGRP address family to the policy above. |

<details><summary><strong>Full input schema (from <code>variables.tf</code>)</strong></summary>

```hcl
variable "tenant_dn" {
  type = string
  # validation: must match ^uni/tn-[^/]+$
}

variable "eigrp_address_family_context" {
  type = object({
    name               = string                                     # REQUIRED, immutable (force-new), 1-64 chars
    active_interval    = optional(string, null)                     # active-route timer (minutes); null = provider default (3)
    external_distance  = optional(string, null)                     # external route admin distance; null = provider default (170)
    internal_distance  = optional(string, null)                     # internal route admin distance; null = provider default (90)
    maximum_path_limit = optional(string, null)                     # max equal-cost paths; null = provider default (8)
    metric_style       = optional(string, null)                     # narrow | wide; null = provider default (narrow)
    annotation         = optional(string, "orchestrator:terraform") # ACI annotation marker (kept identifiable)
    name_alias         = optional(string, null)                     # GUI display alias
    description        = optional(string, null)                     # free-form description
    owner_key          = optional(string, null)                     # client correlation key
    owner_tag          = optional(string, null)                     # client correlation tag
    annotations        = optional(map(string), {})                  # tagAnnotation {key,value} pairs as a {key = value} map
    tags               = optional(map(string), {})                  # tagTag {key,value} pairs as a {key = value} map
  })
  # validation: name is 1-64 chars, matches ^[a-zA-Z0-9_.:-]+$, and metric_style (if set) is narrow or wide
}

variable "vrf_eigrp_relations" {
  type = map(object({
    vrf_dn                             = string                                     # REQUIRED — DN of the parent VRF (fvCtx), wired to parent_dn
    address_family                     = string                                     # REQUIRED — ipv4-ucast | ipv6-ucast
    eigrp_address_family_context_name  = string                                     # REQUIRED — name of an aci_eigrp_address_family_context in the same tenant
    annotation                         = optional(string, "orchestrator:terraform")
    annotations                        = optional(map(string), {})
    tags                               = optional(map(string), {})
  }))
  default = {}
  # validation: vrf_dn matches ^uni/tn-[^/]+/ctx-[^/]+$; address_family is ipv4-ucast or ipv6-ucast;
  #             eigrp_address_family_context_name is 1-64 chars
}
```

</details>

## 🧾 Outputs

| Output | Description | Notes |
|---|---|---|
| `id` | EIGRP address family context DN (`uni/tn-{name}/eigrpCtxAfP-{name}`) | Primary cross-module reference. |
| `name` | EIGRP address family context policy name | For composition / audit. |
| `vrf_eigrp_relation_dns` | Map of `vrf_eigrp_relations` key → relation DN | Empty map when no relations are managed. |

## 🧠 Architecture Notes

- **One keystone, one relation collection.** `aci_eigrp_address_family_context.this` is the single policy
  resource; `aci_relation_from_vrf_to_eigrp_address_family_context.this` is a `for_each` map so bindings are
  added and removed without churning the whole set.
- **Current, not deprecated, parent wiring.** Both resources are confirmed live to expose `parent_dn`;
  neither carries a deprecated `tenant_dn` resource attribute, so this module never has to choose between a
  current and a legacy attribute on either resource.
- **DN-sibling relationship, one module.** The policy and the VRF it tunes are DN siblings under the tenant
  — the relation resource is what actually connects them, and it is authored from the VRF's side of the
  relationship even though it is managed by this module, because it references this module's own policy by
  name.
- **Unmanaged when empty.** `annotations` / `tags` are passed as `null` rather than an empty list when the
  caller supplies no entries, avoiding a spurious diff against provider-computed state.
- **Immutable identity.** `eigrp_address_family_context.name` is force-new: a rename destroys and recreates
  the policy, and any `vrf_eigrp_relations` entries still naming the old value will fail DN validation until
  updated to match.
- **No invented range validation.** Numeric-looking fields (`active_interval`, `external_distance`,
  `internal_distance`, `maximum_path_limit`) have no client-side range enforcement in the live schema; this
  module validates only what the live provider actually enforces (`metric_style`, `address_family`) rather
  than asserting an unverified numeric bound.

## 🧱 Design Principles

| Concern | Secure default | How to opt out (deliberately) |
|---|---|---|
| `eigrp_address_family_context.annotation` | `orchestrator:terraform` — Terraform-managed objects stay identifiable in APIC | Extend the marker; do not blank it. |
| Timers / distances | `null` — every value left at the provider's own computed default | Set explicit values to pin timers/distances against future provider default changes. |
| `annotations` / `tags` | `{}` — no user metadata managed, no spurious diffs | Populate the maps explicitly. |
| `vrf_eigrp_relations` | `{}` — no bindings created | Add entries to bind specific VRF address families to the policy. |
| Transport (provider) | This suite instructs callers to set `insecure = false` with CA trust | The provider default is `insecure = true`; do not keep it as a steady state. |
| Secrets | None accepted or emitted | n/a — this module carries no secret material; credentials are provider config. |

## 🚀 Runbook

```bash
# From the module directory (offline, no credentials, no backend):
terraform init -backend=false
terraform validate
terraform fmt -check
```

- Pin the module by immutable tag: `?ref=v1.0.0` — never a branch.
- This module is plan-only from the library's perspective. A human runs `terraform plan` / `apply` against a
  sub-production APIC from their own pipeline, with a login scoped to the permissions above. No cloud apply
  happens here.

## 🧪 Testing

The offline proof gate for this module:

- ✅ `terraform validate` — parses the module, resolves the `eigrp_address_family_context` and
  `vrf_eigrp_relations` object types, runs every `validation {}` block, and confirms every argument exists in
  the provider schema.
- ✅ `terraform fmt -check` — canonical formatting.
- ⛔ **Not exercised offline** (only a real `plan` / `apply` against an APIC covers these): DN validation of
  `tenant_dn` and `vrf_eigrp_relations[*].vrf_dn` (server-side `validate_relation_dn`), APIC-side rejection
  of out-of-range numeric values, and the computed DNs returned as outputs.

## 💬 Example Output

```text
$ terraform output
id                     = "uni/tn-core-prod/eigrpCtxAfP-core-eigrp-af"
name                   = "core-eigrp-af"
vrf_eigrp_relation_dns = {
  "core-vrf-ipv4" = "uni/tn-core-prod/ctx-core-vrf/rsctxToEigrpCtxAfPol-[core-eigrp-af]-ipv4-ucast"
}
```

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `eigrp_address_family_context.name must be 1-64 characters` | Name is empty or too long | Use a 1-64 character name. |
| `eigrp_address_family_context.name may contain only letters, digits, and the characters _ . : -` | Name has spaces or unsupported characters | Remove spaces/special characters (ACI naming rules). |
| `eigrp_address_family_context.metric_style must be null or one of: narrow, wide` | Invalid `metric_style` value | Use `narrow`, `wide`, or omit the field. |
| `vrf_eigrp_relations[*].address_family must be one of: ipv4-ucast, ipv6-ucast` | Invalid `address_family` value | Use `ipv4-ucast` or `ipv6-ucast`. |
| `vrf_eigrp_relations[*].vrf_dn must be a VRF DN of the form uni/tn-{name}/ctx-{name}` | `vrf_dn` is not a well-formed VRF DN | Pass the VRF module's `id` output, or a DN in `uni/tn-{name}/ctx-{name}` form. |
| Changing `eigrp_address_family_context.name` wants to destroy/recreate the policy | `name` is immutable (force-new) | Treat a rename as a migration; update any `vrf_eigrp_relations` entries naming the old value. |
| Apply fails validating a `vrf_eigrp_relations` entry | The referenced VRF or policy name does not exist | Create the VRF/policy first (or in the same apply); do not disable `validate_relation_dn`. |
| `Post ... 401` / authentication error | Provider not configured or wrong credentials | Configure the `aci` provider with valid credentials and `url`; prefer signature auth for automation. |

## 🔗 Related Docs

- Cisco ACI provider — [`aci_eigrp_address_family_context`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/eigrp_address_family_context)
- Cisco ACI provider — [`aci_relation_from_vrf_to_eigrp_address_family_context`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/relation_from_vrf_to_eigrp_address_family_context)
- Cisco ACI provider — [provider configuration & authentication](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs)
- Cisco APIC object model — classes `eigrpCtxAfPol` (the address family context policy) and
  `fvRsCtxToEigrpCtxAfPol` (the VRF binding).
- Sibling modules: `terraform-aci-tenant`, `terraform-aci-vrf`, `terraform-aci-ospf-policies`,
  `terraform-aci-bgp-policies`, `terraform-aci-l3-outside`.
- This module's `SCOPE.md` — the cross-module contract.

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
