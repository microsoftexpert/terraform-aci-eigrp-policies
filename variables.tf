variable "tenant_dn" {
  type        = string
  description = <<-EOT
    Distinguished Name (DN) of the parent tenant this EIGRP address family context
    policy is created under (e.g. module.tenant.id, DN format uni/tn-{name}). Wired
    to the policy's parent_dn. Required — an EIGRP address family context is a
    tenant-scoped protocol-policy template.
  EOT

  validation {
    condition     = can(regex("^uni/tn-[^/]+$", var.tenant_dn))
    error_message = "tenant_dn must be a tenant DN of the form uni/tn-{name}."
  }
}

variable "eigrp_address_family_context" {
  description = <<-EOT
    The EIGRP address family context policy to manage (resource
    aci_eigrp_address_family_context, class eigrpCtxAfPol, DN
    uni/tn-{name}/eigrpCtxAfP-{name}).

    An EIGRP address family context is a tenant-scoped template of per-address-family
    EIGRP process tuning (active-route timer, administrative distances, maximum
    equal-cost paths, and metric style) bound to a VRF's EIGRP address family through
    `vrf_eigrp_relations`. The minimal call (only `name`) leaves every timer and
    distance at the provider's own computed default — nothing permissive is
    introduced.

    object({
      name                = string                                     # REQUIRED. Policy name; immutable — a change forces replacement. 1-64 chars.
      active_interval     = optional(string, null)                     # Active-route timer, minutes. null leaves the provider default (3).
      external_distance   = optional(string, null)                     # Administrative distance for external routes. null leaves the provider default (170).
      internal_distance   = optional(string, null)                     # Administrative distance for internal routes. null leaves the provider default (90).
      maximum_path_limit  = optional(string, null)                     # Maximum equal-cost paths installed in the routing table. null leaves the provider default (8).
      metric_style        = optional(string, null)                     # narrow | wide. null leaves the provider default (narrow).
      annotation          = optional(string, "orchestrator:terraform") # ACI annotation marker; preserved so Terraform-managed objects are identifiable in APIC.
      name_alias          = optional(string, null)                     # Display alias shown in the APIC GUI.
      description         = optional(string, null)                     # Free-form description.
      owner_key           = optional(string, null)                     # Client correlation key.
      owner_tag           = optional(string, null)                     # Client correlation tag.
      annotations         = optional(map(string), {})                  # tagAnnotation {key,value} pairs as a {key = value} map. Empty manages none.
      tags                = optional(map(string), {})                  # tagTag {key,value} pairs as a {key = value} map. Empty manages none.
    })
  EOT

  type = object({
    name               = string
    active_interval    = optional(string, null)
    external_distance  = optional(string, null)
    internal_distance  = optional(string, null)
    maximum_path_limit = optional(string, null)
    metric_style       = optional(string, null)
    annotation         = optional(string, "orchestrator:terraform")
    name_alias         = optional(string, null)
    description        = optional(string, null)
    owner_key          = optional(string, null)
    owner_tag          = optional(string, null)
    annotations        = optional(map(string), {})
    tags               = optional(map(string), {})
  })

  validation {
    condition     = length(var.eigrp_address_family_context.name) >= 1 && length(var.eigrp_address_family_context.name) <= 64
    error_message = "eigrp_address_family_context.name must be 1-64 characters (the ACI managed-object name limit)."
  }
  validation {
    condition     = can(regex("^[a-zA-Z0-9_.:-]+$", var.eigrp_address_family_context.name))
    error_message = "eigrp_address_family_context.name may contain only letters, digits, and the characters _ . : - (ACI naming rules; no spaces)."
  }
  validation {
    condition     = var.eigrp_address_family_context.metric_style == null || contains(["narrow", "wide"], var.eigrp_address_family_context.metric_style)
    error_message = "eigrp_address_family_context.metric_style must be null or one of: narrow, wide."
  }
}

variable "vrf_eigrp_relations" {
  description = <<-EOT
    Bindings of a VRF's EIGRP address family to this tenant's EIGRP address family
    context policy (resource aci_relation_from_vrf_to_eigrp_address_family_context,
    class fvRsCtxToEigrpCtxAfPol, DN
    uni/tn-{name}/ctx-{name}/rsctxToEigrpCtxAfPol-[{tnEigrpCtxAfPolName}]-{af}), as a
    map keyed by a stable natural key (typically "{vrf}-{address_family}"). The VRF
    itself is owned by terraform-aci-vrf and is consumed here by DN. Empty (the
    default) creates no bindings.

    map(object({
      vrf_dn                             = string                                     # REQUIRED. DN of the parent VRF (fvCtx), e.g. module.vrf.id — wired to parent_dn.
      address_family                     = string                                     # REQUIRED. ipv4-ucast | ipv6-ucast.
      eigrp_address_family_context_name  = string                                     # REQUIRED. Name of an aci_eigrp_address_family_context policy in the same tenant.
      annotation                         = optional(string, "orchestrator:terraform")  # ACI annotation marker.
      annotations                        = optional(map(string), {})                  # tagAnnotation {key,value} pairs as a {key = value} map. Empty manages none.
      tags                               = optional(map(string), {})                  # tagTag {key,value} pairs as a {key = value} map. Empty manages none.
    }))
  EOT

  type = map(object({
    vrf_dn                            = string
    address_family                    = string
    eigrp_address_family_context_name = string
    annotation                        = optional(string, "orchestrator:terraform")
    annotations                       = optional(map(string), {})
    tags                              = optional(map(string), {})
  }))
  default = {}

  validation {
    condition     = alltrue([for k, r in var.vrf_eigrp_relations : can(regex("^uni/tn-[^/]+/ctx-[^/]+$", r.vrf_dn))])
    error_message = "Every vrf_eigrp_relations[*].vrf_dn must be a VRF DN of the form uni/tn-{name}/ctx-{name}."
  }
  validation {
    condition     = alltrue([for k, r in var.vrf_eigrp_relations : contains(["ipv4-ucast", "ipv6-ucast"], r.address_family)])
    error_message = "Every vrf_eigrp_relations[*].address_family must be one of: ipv4-ucast, ipv6-ucast."
  }
  validation {
    condition     = alltrue([for k, r in var.vrf_eigrp_relations : length(r.eigrp_address_family_context_name) >= 1 && length(r.eigrp_address_family_context_name) <= 64])
    error_message = "Every vrf_eigrp_relations[*].eigrp_address_family_context_name must be 1-64 characters (the ACI managed-object name limit)."
  }
}
