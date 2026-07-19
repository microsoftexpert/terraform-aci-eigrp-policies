# ── Keystone: the EIGRP address family context policy ───────────────────────────
# The EIGRP address family context (eigrpCtxAfPol) is a tenant-scoped template of
# per-address-family EIGRP process tuning (active-route timer, administrative
# distances, maximum equal-cost paths, metric style), bound to a VRF's EIGRP
# address family through the relation resource below. Its id is the Distinguished
# Name uni/tn-{tenant}/eigrpCtxAfP-{name}. `name` is immutable — a change forces a
# new policy. The parent tenant is referenced through parent_dn, the current
# attribute confirmed against the live provider schema.
resource "aci_eigrp_address_family_context" "this" {
  parent_dn = var.tenant_dn
  name      = var.eigrp_address_family_context.name

  active_interval    = var.eigrp_address_family_context.active_interval
  external_distance  = var.eigrp_address_family_context.external_distance
  internal_distance  = var.eigrp_address_family_context.internal_distance
  maximum_path_limit = var.eigrp_address_family_context.maximum_path_limit
  metric_style       = var.eigrp_address_family_context.metric_style

  annotation  = var.eigrp_address_family_context.annotation
  name_alias  = var.eigrp_address_family_context.name_alias
  description = var.eigrp_address_family_context.description
  owner_key   = var.eigrp_address_family_context.owner_key
  owner_tag   = var.eigrp_address_family_context.owner_tag

  # ACI metadata lists (tagAnnotation / tagTag). Accepted as {key = value} maps for
  # ergonomics and converted to the provider's {key, value} object shape. Left null
  # when empty so the module never fights provider-computed state.
  annotations = length(var.eigrp_address_family_context.annotations) > 0 ? [
    for k, v in var.eigrp_address_family_context.annotations : { key = k, value = v }
  ] : null
  tags = length(var.eigrp_address_family_context.tags) > 0 ? [
    for k, v in var.eigrp_address_family_context.tags : { key = k, value = v }
  ] : null
}

# ── Relationship: bind a VRF's EIGRP address family to this policy ─────────────
# aci_relation_from_vrf_to_eigrp_address_family_context (class fvRsCtxToEigrpCtxAfPol)
# is authored from the VRF side of the relationship but managed here because it
# references this module's own aci_eigrp_address_family_context policy by name. The
# VRF itself is owned by terraform-aci-vrf and is consumed by DN (parent_dn — the
# current attribute on this resource). Iterated with for_each over a keyed map —
# never count — so inserts/removals never churn the set.
resource "aci_relation_from_vrf_to_eigrp_address_family_context" "this" {
  for_each = var.vrf_eigrp_relations

  parent_dn                         = each.value.vrf_dn
  address_family                    = each.value.address_family
  eigrp_address_family_context_name = each.value.eigrp_address_family_context_name
  annotation                        = each.value.annotation

  annotations = length(each.value.annotations) > 0 ? [
    for k, v in each.value.annotations : { key = k, value = v }
  ] : null
  tags = length(each.value.tags) > 0 ? [
    for k, v in each.value.tags : { key = k, value = v }
  ] : null
}
