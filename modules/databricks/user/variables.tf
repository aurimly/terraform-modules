variable "users" {
  description = "Map of module-created account-level Databricks users (databricks_user) keyed by an arbitrary stable identifier. Requires a conventional account-level provider; import and adoption of existing identities are unsupported."
  type = map(object({
    user_name                = string
    display_name             = optional(string)
    external_id              = optional(string)
    active                   = bool
    disable_as_user_deletion = optional(bool, true)
  }))
  default = {}

  validation {
    condition     = var.users == null ? false : alltrue([for k in keys(var.users) : length(trimspace(k)) > 0])
    error_message = "User map keys must be non-empty strings."
  }

  validation {
    condition = var.users == null ? false : alltrue([
      for u in values(var.users) :
      u == null ? false : (
        u.user_name == null ? false : (
          length(trimspace(u.user_name)) > 0 &&
          (u.active == null ? false : true) &&
          (u.display_name == null ? true : length(trimspace(u.display_name)) > 0) &&
          (u.external_id == null ? true : length(trimspace(u.external_id)) > 0)
        )
      )
    ])
    error_message = "Each user must set a non-empty user_name, a non-null active boolean, and non-blank display_name and external_id when set."
  }

  validation {
    condition = var.users == null ? false : length([
      for u in values(var.users) :
      u == null ? "" : (u.user_name == null ? "" : lower(trimspace(u.user_name)))
      ]) == length(distinct([
        for u in values(var.users) :
        u == null ? "" : (u.user_name == null ? "" : lower(trimspace(u.user_name)))
    ]))
    error_message = "User user_name values must be unique case-insensitively within the map."
  }
}
