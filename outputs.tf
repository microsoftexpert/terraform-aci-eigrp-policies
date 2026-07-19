output "id" {
  description = <<-EOT
    Distinguished Name (DN) of the EIGRP address family context policy —
    uni/tn-{tenant}/eigrpCtxAfP-{name}. This is the primary cross-module reference:
    pass it (or reference eigrp_address_family_context.name within the tenant) to a
    vrf_eigrp_relations entry that binds a VRF's EIGRP address family to this
    policy.
  EOT
  value       = aci_eigrp_address_family_context.this.id
}

output "name" {
  description = "The EIGRP address family context policy name (eigrpCtxAfPol.name)."
  value       = aci_eigrp_address_family_context.this.name
}

output "vrf_eigrp_relation_dns" {
  description = "Map of vrf_eigrp_relations key => relation DN (fvRsCtxToEigrpCtxAfPol) for every managed VRF-to-policy binding."
  value       = { for k, r in aci_relation_from_vrf_to_eigrp_address_family_context.this : k => r.id }
}
