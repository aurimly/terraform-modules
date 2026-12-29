variable "network_rules" {
  description = "Map of Snowflake network rules keyed by an arbitrary identifier. Each entry creates one snowflake_network_rule."
  type = map(object({
    database   = string
    schema     = string
    name       = string
    type       = string
    mode       = string
    value_list = list(string)
    comment    = optional(string)
  }))
  default = {}

  validation {
    condition = alltrue([
      for r in var.network_rules :
      length(trimspace(r.database)) > 0 && length(trimspace(r.schema)) > 0 && length(trimspace(r.name)) > 0 &&
      can(regex("^[^|.\"]+$", r.database)) && can(regex("^[^|.\"]+$", r.schema)) && can(regex("^[^|.\"]+$", r.name))
    ])
    error_message = "database, schema and name must be non-empty and must not contain \"|\", \" or . (provider limitation on identifiers; values with these characters don't survive apply and break imports)."
  }

  validation {
    condition = alltrue([
      for r in var.network_rules : contains(["IPV4", "IPV6", "AWSVPCEID", "AZURELINKID", "GCPPSCID", "HOST_PORT", "PRIVATE_HOST_PORT", "COMPUTE_POOL"], upper(r.type))
    ])
    error_message = "type must be one of IPV4, IPV6, AWSVPCEID, AZURELINKID, GCPPSCID, HOST_PORT, PRIVATE_HOST_PORT or COMPUTE_POOL (case-insensitive)."
  }

  validation {
    condition = alltrue([
      for r in var.network_rules : contains(["INGRESS", "INTERNAL_STAGE", "SNOWFLAKE_MANAGED_STORAGE_VOLUME", "EGRESS", "POSTGRES_INGRESS", "POSTGRES_EGRESS", "DATA_CONNECTIVITY_PROXY_EGRESS"], upper(r.mode))
    ])
    error_message = "mode must be one of INGRESS, INTERNAL_STAGE, SNOWFLAKE_MANAGED_STORAGE_VOLUME, EGRESS, POSTGRES_INGRESS, POSTGRES_EGRESS or DATA_CONNECTIVITY_PROXY_EGRESS (case-insensitive)."
  }

  validation {
    condition = alltrue([
      for r in var.network_rules : (
        (upper(r.type) != "IPV6" || upper(r.mode) == "INGRESS") &&
        (upper(r.type) != "COMPUTE_POOL" || upper(r.mode) == "INGRESS") &&
        (upper(r.type) != "PRIVATE_HOST_PORT" || upper(r.mode) == "EGRESS") &&
        (upper(r.mode) != "SNOWFLAKE_MANAGED_STORAGE_VOLUME" || upper(r.type) == "AWSVPCEID") &&
        (upper(r.mode) != "DATA_CONNECTIVITY_PROXY_EGRESS" || upper(r.type) == "HOST_PORT")
      )
    ])
    error_message = "unsupported type/mode combination: IPV6 and COMPUTE_POOL require INGRESS; PRIVATE_HOST_PORT requires EGRESS; SNOWFLAKE_MANAGED_STORAGE_VOLUME requires AWSVPCEID; DATA_CONNECTIVITY_PROXY_EGRESS requires HOST_PORT."
  }

  validation {
    condition = alltrue([
      for r in var.network_rules :
      length(r.value_list) > 0 && alltrue([for v in r.value_list : length(trimspace(v)) > 0])
    ])
    error_message = "value_list must be non-empty and contain no blank entries."
  }

  validation {
    condition = alltrue(flatten([
      for key, r in var.network_rules : [
        for other_key, o in var.network_rules :
        key == other_key || upper(r.database) != upper(o.database) || upper(r.schema) != upper(o.schema) || upper(r.name) != upper(o.name)
      ]
    ]))
    error_message = "network rule (database, schema, name) triples must be unique case-insensitively — two entries sharing a triple conflict at apply."
  }
}
