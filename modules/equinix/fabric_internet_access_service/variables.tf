variable "internet_access_services" {
  description = "Map of Equinix Fabric Internet Access services keyed by an arbitrary unique identifier. Each entry creates one equinix_fabric_internet_access_service."
  type = map(object({
    name             = string
    type             = string # SINGLE_IA, DUAL_IA
    bandwidth        = optional(number)
    bandwidth_commit = optional(number)
    project = object({
      project_id = string
    })
    account = object({
      account_number = string
    })
    billing = object({
      type = string # FIXED, USAGE_BASED, BURST_BASED
    })
    order = optional(object({
      purchase_order_number = optional(string)
    }))
    routing_protocol = object({
      type = string # BGP, DIRECT, STATIC
      connections = list(object({
        uuid = string
        peering_ipv4 = optional(object({
          equinix_peer_ip = optional(string)
          equinix_vrrp_ip = optional(string)
        }))
        peering_ipv6 = optional(object({
          equinix_peer_ip = optional(string)
          equinix_vrrp_ip = optional(string)
        }))
      }))
      customer_routes = optional(list(object({
        ip_block = object({
          uuid = string
        })
      })), [])
      export_policy      = optional(string)                    # BGP only: FULL, DEFAULT, FULL_DEFAULT, PARTIAL
      asn                = optional(object({ uuid = string })) # BGP only
      customer_asn       = optional(number)                    # BGP only
      customer_asn_range = optional(string)                    # BGP only: BITS_16, BITS_32
    })
    timeouts = optional(object({
      delete = optional(string)
    }))
  }))

  validation {
    condition     = alltrue([for s in var.internet_access_services : length(s.name) > 0])
    error_message = "name must not be empty."
  }

  validation {
    condition     = alltrue([for s in var.internet_access_services : contains(["SINGLE_IA", "DUAL_IA"], s.type)])
    error_message = "type must be SINGLE_IA or DUAL_IA (case-sensitive)."
  }

  validation {
    condition     = alltrue([for s in var.internet_access_services : contains(["FIXED", "USAGE_BASED", "BURST_BASED"], s.billing.type)])
    error_message = "billing.type must be one of FIXED, USAGE_BASED or BURST_BASED (case-sensitive)."
  }

  validation {
    condition     = alltrue([for s in var.internet_access_services : contains(["BGP", "DIRECT", "STATIC"], s.routing_protocol.type)])
    error_message = "routing_protocol.type must be one of BGP, DIRECT or STATIC (case-sensitive)."
  }

  validation {
    condition = alltrue([
      for s in var.internet_access_services :
      length(s.routing_protocol.connections) >= 1 &&
      (s.type != "DUAL_IA" || length(s.routing_protocol.connections) == 2) &&
      alltrue([for c in s.routing_protocol.connections : length(c.uuid) > 0]) &&
      alltrue([for r in s.routing_protocol.customer_routes : length(r.ip_block.uuid) > 0])
    ])
    error_message = "routing_protocol.connections must contain at least one entry (exactly two for DUAL_IA); connection and customer route IP block uuids must not be empty."
  }

  validation {
    condition = alltrue([
      for s in var.internet_access_services :
      length(s.project.project_id) > 0 && length(s.account.account_number) > 0
    ])
    error_message = "project.project_id and account.account_number must not be empty."
  }

  validation {
    condition = alltrue([
      for s in var.internet_access_services :
      (s.routing_protocol.export_policy == null || contains(["FULL", "DEFAULT", "FULL_DEFAULT", "PARTIAL"], s.routing_protocol.export_policy)) &&
      (s.routing_protocol.customer_asn_range == null || contains(["BITS_16", "BITS_32"], s.routing_protocol.customer_asn_range))
    ])
    error_message = "routing_protocol.export_policy must be one of FULL, DEFAULT, FULL_DEFAULT or PARTIAL and customer_asn_range one of BITS_16 or BITS_32 (case-sensitive)."
  }

  validation {
    condition = alltrue([
      for s in var.internet_access_services :
      s.routing_protocol.type == "BGP" || (
        s.routing_protocol.export_policy == null &&
        s.routing_protocol.asn == null &&
        s.routing_protocol.customer_asn == null &&
        s.routing_protocol.customer_asn_range == null
      )
    ])
    error_message = "export_policy, asn, customer_asn and customer_asn_range are BGP only; leave them unset for DIRECT or STATIC services."
  }
}

variable "bgp_auth_keys" {
  description = "Map of service key => BGP authentication key (sensitive). Keys must match var.internet_access_services keys."
  type        = map(string)
  sensitive   = true
  default     = {}

  validation {
    condition     = nonsensitive(alltrue([for k in keys(var.bgp_auth_keys) : contains(keys(var.internet_access_services), k)]))
    error_message = "every bgp_auth_keys key must be a key of var.internet_access_services."
  }
}
