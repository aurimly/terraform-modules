variable "network_policies" {
  description = "Map of Snowflake network policies keyed by an arbitrary identifier. Each entry creates one snowflake_network_policy."
  type = map(object({
    name                      = string
    allowed_ip_list           = optional(list(string))
    blocked_ip_list           = optional(list(string))
    allowed_network_rule_list = optional(list(string))
    blocked_network_rule_list = optional(list(string))
    comment                   = optional(string)
  }))
  default = {}

  validation {
    condition = alltrue([
      for p in var.network_policies : length(trimspace(p.name)) > 0 && can(regex("^[^|.\"]+$", p.name))
    ])
    error_message = "name must be non-empty and must not contain \"|\", \" or . (provider limitation on network policy identifiers; values with these characters don't survive apply and break imports)."
  }

  validation {
    condition = alltrue([
      for p in var.network_policies : alltrue([
        for ip in coalesce(p.blocked_ip_list, []) : length(trimspace(ip)) > 0 && trimspace(ip) != "0.0.0.0/0"
      ])
    ])
    error_message = "blocked_ip_list entries must be non-empty and must not contain 0.0.0.0/0 (add allowed addresses to allowed_ip_list instead; the provider rejects 0.0.0.0/0 in blocked_ip_list)."
  }

  validation {
    condition = alltrue([
      for p in var.network_policies : alltrue([
        for ip in coalesce(p.allowed_ip_list, []) : length(trimspace(ip)) > 0
      ])
    ])
    error_message = "allowed_ip_list entries must be non-empty IPv4 addresses/CIDRs."
  }

  validation {
    condition = alltrue([
      for p in var.network_policies : alltrue([
        for r in concat(coalesce(p.allowed_network_rule_list, []), coalesce(p.blocked_network_rule_list, [])) : length(trimspace(r)) > 0
      ])
    ])
    error_message = "allowed_network_rule_list and blocked_network_rule_list entries must be non-empty fully qualified network rule names."
  }

  validation {
    condition = alltrue(flatten([
      for key, p in var.network_policies : [
        for other_key, o in var.network_policies :
        key == other_key || upper(p.name) != upper(o.name)
      ]
    ]))
    error_message = "network policy names must be unique within the account case-insensitively — two entries sharing a name conflict at apply."
  }
}
