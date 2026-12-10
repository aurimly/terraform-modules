variable "apis" {
  description = "Map of API Definitions APIs keyed by an arbitrary stable identifier. Each entry creates one akamai_apidefinitions_api from the Akamai JSON payload; contract_id is the bare ID (the provider does not accept the ctr_ prefix) and group_id is numeric."
  type = map(object({
    contract_id = string
    group_id    = number
    api         = string
  }))
  default = {}

  validation {
    condition     = alltrue([for a in values(var.apis) : length(trimspace(a.contract_id)) > 0 && !startswith(a.contract_id, "ctr_")])
    error_message = "Every API needs a non-blank contract_id without the ctr_ prefix (the provider sends it verbatim and blocks in-place changes)."
  }

  validation {
    condition     = alltrue([for a in values(var.apis) : a.group_id > 0])
    error_message = "Every API needs a positive numeric group_id (without the grp_ prefix)."
  }

  validation {
    condition = alltrue([
      for a in values(var.apis) :
      length(trimspace(a.api)) > 0 && can(keys(jsondecode(a.api)))
    ])
    error_message = "Every API needs a non-empty JSON object as api; contractId/groupId/id/recordVersion must not appear inside the payload."
  }
}

variable "resource_operations" {
  description = "Map of API resource-operation sets keyed by an arbitrary stable identifier. Each entry upserts resource operations on an API, referenced by api_key or raw api_id."
  type = map(object({
    api_key             = optional(string)
    api_id              = optional(number)
    resource_operations = string
  }))
  default = {}

  validation {
    condition = alltrue([
      for r in values(var.resource_operations) :
      (r.api_key == null) != (r.api_id == null)
    ])
    error_message = "Each resource_operations entry must set exactly one of api_key or api_id."
  }

  validation {
    condition = alltrue([
      for r in values(var.resource_operations) :
      r.api_key == null || contains(keys(var.apis), r.api_key)
    ])
    error_message = "Every resource_operations[*].api_key must name an entry of apis."
  }

  validation {
    condition = alltrue([
      for r in values(var.resource_operations) :
      length(trimspace(r.resource_operations)) > 0 && can(keys(jsondecode(r.resource_operations).operations))
    ])
    error_message = "resource_operations must be a non-empty JSON object containing an `operations` object."
  }
}

variable "activations" {
  description = "Map of API activations keyed by an arbitrary stable identifier. Each entry activates an API version on STAGING or PRODUCTION, referenced by api_key or raw api_id (raw references must pin version)."
  type = map(object({
    api_key                   = optional(string)
    api_id                    = optional(number)
    version                   = optional(number)
    network                   = string
    notes                     = optional(string)
    notification_recipients   = optional(list(string), [])
    auto_acknowledge_warnings = optional(bool, false)
  }))
  default = {}

  validation {
    condition = alltrue([
      for a in values(var.activations) :
      (a.api_key == null) != (a.api_id == null)
    ])
    error_message = "Each activation must set exactly one of api_key or api_id."
  }

  validation {
    condition = alltrue([
      for a in values(var.activations) :
      a.api_key == null || contains(keys(var.apis), a.api_key)
    ])
    error_message = "Every activations[*].api_key must name an entry of apis."
  }

  validation {
    condition     = alltrue([for a in values(var.activations) : contains(["STAGING", "PRODUCTION"], a.network)])
    error_message = "activations[*].network must be STAGING or PRODUCTION (case-sensitive)."
  }

  validation {
    condition     = alltrue([for a in values(var.activations) : a.api_id == null || a.version != null])
    error_message = "An activation attached by raw api_id must pin version; the module can only default it from an in-module API's latest_version."
  }

  validation {
    condition     = alltrue([for a in values(var.activations) : a.version == null || a.version > 0])
    error_message = "activations[*].version must be positive when set."
  }

  validation {
    condition     = alltrue([for a in values(var.activations) : a.notes == null || length(a.notes) <= 1000])
    error_message = "activations[*].notes must be at most 1000 characters."
  }

  validation {
    condition = alltrue([
      for a in values(var.activations) :
      length(a.notification_recipients) <= 30 &&
      alltrue([for e in a.notification_recipients : can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", e))])
    ])
    error_message = "activations[*].notification_recipients must contain at most 30 valid email addresses."
  }
}
