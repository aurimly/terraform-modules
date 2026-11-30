variable "edge_hostnames" {
  description = "Map of edge hostnames keyed by an arbitrary unique identifier. A bare prefix is stored with the .edgesuite.net suffix appended by the provider; spell out .edgekey.net (Enhanced TLS, certificate enrollment ID required) or .akamaized.net (shared cert, prefix 4-63 chars) explicitly. Only ttl, ip_behavior and https_service_binding can be updated after creation; changing anything else forces replacement (edge_hostname, certificate, use_cases) or is rejected (product_id)."
  type = map(object({
    edge_hostname         = string
    contract_id           = string
    group_id              = string
    product_id            = string
    ip_behavior           = string
    ttl                   = optional(number)
    status_update_email   = optional(list(string))
    certificate           = optional(number)
    use_cases             = optional(string)
    https_service_binding = optional(string)
  }))

  validation {
    condition     = alltrue([for h in var.edge_hostnames : length(trimspace(h.edge_hostname)) > 0])
    error_message = "edge_hostname must not be empty or whitespace."
  }

  validation {
    condition = alltrue([for h in var.edge_hostnames : contains([
      "IPV4", "IPV6_PERFORMANCE", "IPV6_COMPLIANCE",
    ], h.ip_behavior)])
    error_message = "ip_behavior must be IPV4, IPV6_PERFORMANCE or IPV6_COMPLIANCE, spelled as the API returns them to avoid drift."
  }

  validation {
    condition = alltrue([for h in var.edge_hostnames :
      !can(regex("\\.edgekey\\.net$", trimspace(lower(h.edge_hostname)))) || h.certificate != null
    ])
    error_message = "certificate (the CPS enrollment ID) is required for Enhanced TLS edge hostnames ending in .edgekey.net."
  }

  validation {
    condition = alltrue([for h in var.edge_hostnames :
      h.certificate == null || h.certificate > 0
    ])
    error_message = "certificate must be a positive CPS enrollment ID."
  }

  validation {
    condition = alltrue([for h in var.edge_hostnames :
      h.use_cases == null || can(jsondecode(h.use_cases))
    ])
    error_message = "use_cases must be a JSON-encoded list of use case objects."
  }

  validation {
    condition = alltrue([for h in var.edge_hostnames :
      h.https_service_binding == null || contains(["H2", "H3", "H2_AND_H3"], h.https_service_binding)
    ])
    error_message = "https_service_binding must be H2, H3 or H2_AND_H3."
  }
}
