variable "masking_policies" {
  description = "Map of Snowflake masking policies keyed by an arbitrary identifier. Each entry creates one snowflake_masking_policy; argument is an ordered list (signature order is load-bearing)."
  type = map(object({
    database = string
    schema   = string
    name     = string
    argument = list(object({
      name = string
      type = string
    }))
    body                  = string
    return_data_type      = string
    exempt_other_policies = optional(bool)
    comment               = optional(string)
  }))
  default = {}

  validation {
    condition = alltrue([
      for p in var.masking_policies :
      length(trimspace(p.database)) > 0 && length(trimspace(p.schema)) > 0 && length(trimspace(p.name)) > 0 &&
      can(regex("^[^|.\"]+$", p.database)) && can(regex("^[^|.\"]+$", p.schema)) && can(regex("^[^|.\"]+$", p.name))
    ])
    error_message = "database, schema and name must be non-empty and must not contain \"|\", \" or . (provider limitation on identifiers; values with these characters don't survive apply and break imports)."
  }

  validation {
    condition = alltrue([
      for p in var.masking_policies :
      length(p.argument) > 0 &&
      alltrue([for a in p.argument : length(trimspace(a.name)) > 0 && length(trimspace(a.type)) > 0])
    ])
    error_message = "argument must be a non-empty list and each argument needs a non-empty name and type."
  }

  validation {
    condition = alltrue([
      for p in var.masking_policies :
      length(distinct([for a in p.argument : upper(trimspace(a.name))])) == length(p.argument)
    ])
    error_message = "argument names must be unique within a masking policy case-insensitively — duplicate argument names are rejected by Snowflake."
  }

  validation {
    condition = alltrue([
      for p in var.masking_policies :
      length(trimspace(p.body)) > 0 && length(trimspace(p.return_data_type)) > 0
    ])
    error_message = "body and return_data_type must be non-blank."
  }

  validation {
    condition = alltrue(flatten([
      for key, p in var.masking_policies : [
        for other_key, o in var.masking_policies :
        key == other_key || upper(p.database) != upper(o.database) || upper(p.schema) != upper(o.schema) || upper(p.name) != upper(o.name)
      ]
    ]))
    error_message = "masking policy (database, schema, name) triples must be unique case-insensitively — two entries sharing a triple conflict at apply."
  }
}
