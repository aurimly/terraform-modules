variable "service_principals" {
  description = "Map of module-created account-level Databricks service principals (databricks_service_principal) keyed by an arbitrary stable identifier. Requires a conventional account-level provider; import and adoption of existing identities are unsupported."
  type = map(object({
    display_name             = optional(string)
    application_id           = optional(string)
    external_id              = optional(string)
    active                   = bool
    disable_as_user_deletion = optional(bool, true)
  }))
  default = {}

  validation {
    condition     = var.service_principals == null ? false : alltrue([for k in keys(var.service_principals) : length(trimspace(k)) > 0])
    error_message = "Service principal map keys must be non-empty strings."
  }

  validation {
    condition = var.service_principals == null ? false : alltrue([
      for sp in values(var.service_principals) :
      sp == null ? false : (
        (sp.active == null ? false : true) &&
        (sp.display_name == null ? true : length(trimspace(sp.display_name)) > 0) &&
        (sp.application_id == null ? true : length(trimspace(sp.application_id)) > 0) &&
        (sp.external_id == null ? true : length(trimspace(sp.external_id)) > 0) &&
        (
          (sp.display_name != null) ||
          (sp.application_id != null)
        )
      )
    ])
    error_message = "Each service principal must set a non-null active boolean, at least one of display_name or application_id, and non-blank supplied display_name, application_id and external_id values."
  }

  validation {
    condition = var.service_principals == null ? false : length([
      for sp in values(var.service_principals) :
      lower(trimspace(sp.application_id))
      if sp == null ? false : sp.application_id != null
      ]) == length(distinct([
        for sp in values(var.service_principals) :
        lower(trimspace(sp.application_id))
        if sp == null ? false : sp.application_id != null
    ]))
    error_message = "Service principal application_id values must be unique case-insensitively within the map."
  }
}
