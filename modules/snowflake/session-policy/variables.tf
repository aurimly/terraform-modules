variable "session_policies" {
  description = "Map of Snowflake session policies keyed by an arbitrary identifier. Each entry creates one snowflake_session_policy."
  type = map(object({
    database                     = string
    schema                       = string
    name                         = string
    comment                      = optional(string)
    session_idle_timeout_mins    = optional(number)
    session_ui_idle_timeout_mins = optional(number)
    allowed_secondary_roles = optional(object({
      all   = optional(bool)
      none  = optional(bool)
      roles = optional(list(string))
    }))
    blocked_secondary_roles = optional(object({
      all   = optional(bool)
      none  = optional(bool)
      roles = optional(list(string))
    }))
  }))
  default = {}

  validation {
    condition = alltrue([
      for p in var.session_policies :
      length(trimspace(p.database)) > 0 && length(trimspace(p.schema)) > 0 && length(trimspace(p.name)) > 0 &&
      can(regex("^[^|.\"]+$", p.database)) && can(regex("^[^|.\"]+$", p.schema)) && can(regex("^[^|.\"]+$", p.name))
    ])
    error_message = "database, schema and name must be non-empty and must not contain \"|\", \" or . (provider limitation on identifiers; values with these characters don't survive apply and break imports)."
  }

  validation {
    condition = alltrue(flatten([
      for key, p in var.session_policies : [
        for other_key, o in var.session_policies :
        key == other_key || upper(p.database) != upper(o.database) || upper(p.schema) != upper(o.schema) || upper(p.name) != upper(o.name)
      ]
    ]))
    error_message = "session policy (database, schema, name) triples must be unique case-insensitively — two entries sharing a triple conflict at apply."
  }

  validation {
    condition = alltrue([
      for p in var.session_policies :
      (p.session_idle_timeout_mins == null || p.session_idle_timeout_mins >= 1) &&
      (p.session_ui_idle_timeout_mins == null || p.session_ui_idle_timeout_mins >= 1)
    ])
    error_message = "session_idle_timeout_mins and session_ui_idle_timeout_mins must be 1 or greater when set."
  }

  validation {
    condition = alltrue([
      for p in var.session_policies : p.allowed_secondary_roles == null ? true : (
        (p.allowed_secondary_roles.all == null || p.allowed_secondary_roles.all == true) &&
        (p.allowed_secondary_roles.none == null || p.allowed_secondary_roles.none == true) &&
        ((p.allowed_secondary_roles.all == true ? 1 : 0) + (p.allowed_secondary_roles.none == true ? 1 : 0) + (p.allowed_secondary_roles.roles != null && length(p.allowed_secondary_roles.roles) > 0 ? 1 : 0) == 1) &&
        (p.allowed_secondary_roles.roles == null || (length(p.allowed_secondary_roles.roles) > 0 && alltrue([for r in p.allowed_secondary_roles.roles : length(trimspace(r)) > 0])))
      )
    ])
    error_message = "allowed_secondary_roles must set exactly one of all = true, none = true, or a non-empty roles list without blank entries; omit the block instead of setting false."
  }

  validation {
    condition = alltrue([
      for p in var.session_policies : p.blocked_secondary_roles == null ? true : (
        (p.blocked_secondary_roles.all == null || p.blocked_secondary_roles.all == true) &&
        (p.blocked_secondary_roles.none == null || p.blocked_secondary_roles.none == true) &&
        ((p.blocked_secondary_roles.all == true ? 1 : 0) + (p.blocked_secondary_roles.none == true ? 1 : 0) + (p.blocked_secondary_roles.roles != null && length(p.blocked_secondary_roles.roles) > 0 ? 1 : 0) == 1) &&
        (p.blocked_secondary_roles.roles == null || (length(p.blocked_secondary_roles.roles) > 0 && alltrue([for r in p.blocked_secondary_roles.roles : length(trimspace(r)) > 0])))
      )
    ])
    error_message = "blocked_secondary_roles must set exactly one of all = true, none = true, or a non-empty roles list without blank entries; omit the block instead of setting false."
  }
}

variable "account_attachments" {
  description = "Map of account-level session policy attachments keyed by an arbitrary identifier. Each entry creates one snowflake_account_session_policy_attachment; scopes ACCOUNT, PERSON_USERS and SERVICE_USERS are unique across the map."
  type = map(object({
    session_policy_key  = optional(string)
    session_policy_name = optional(string)
    scope               = string
  }))
  default = {}

  validation {
    condition = alltrue([
      for a in var.account_attachments : contains(["ACCOUNT", "PERSON_USERS", "SERVICE_USERS"], upper(a.scope))
    ])
    error_message = "account attachment scope is required and must be ACCOUNT, PERSON_USERS or SERVICE_USERS (case-insensitive) — an explicit scope prevents a typo from silently widening to account-wide."
  }

  validation {
    condition = alltrue([
      for a in var.account_attachments :
      (a.session_policy_key != null ? 1 : 0) + (a.session_policy_name != null ? 1 : 0) == 1
    ])
    error_message = "each account attachment must set exactly one of session_policy_key or session_policy_name."
  }

  validation {
    condition = alltrue([
      for a in var.account_attachments :
      a.session_policy_key == null || contains(keys(var.session_policies), a.session_policy_key)
    ])
    error_message = "account attachment session_policy_key must name an entry of var.session_policies."
  }

  validation {
    condition = alltrue([
      for a in var.account_attachments :
      a.session_policy_name == null || length(trimspace(a.session_policy_name)) > 0
    ])
    error_message = "account attachment session_policy_name must be non-blank when set."
  }

  validation {
    condition = alltrue(flatten([
      for key, a in var.account_attachments : [
        for other_key, o in var.account_attachments :
        key == other_key || upper(a.scope) != upper(o.scope)
      ]
    ]))
    error_message = "account attachment scopes (ACCOUNT, PERSON_USERS, SERVICE_USERS) must be unique across account_attachments — Snowflake allows one policy per scope."
  }
}

variable "user_attachments" {
  description = "Map of per-user session policy attachments keyed by an arbitrary identifier. Each entry creates one snowflake_user_session_policy_attachment."
  type = map(object({
    session_policy_key  = optional(string)
    session_policy_name = optional(string)
    user_name           = string
  }))
  default = {}

  validation {
    condition = alltrue([
      for a in var.user_attachments :
      (a.session_policy_key != null ? 1 : 0) + (a.session_policy_name != null ? 1 : 0) == 1
    ])
    error_message = "each user attachment must set exactly one of session_policy_key or session_policy_name."
  }

  validation {
    condition = alltrue([
      for a in var.user_attachments :
      a.session_policy_key == null || contains(keys(var.session_policies), a.session_policy_key)
    ])
    error_message = "user attachment session_policy_key must name an entry of var.session_policies."
  }

  validation {
    condition = alltrue([
      for a in var.user_attachments :
      (a.session_policy_name == null || length(trimspace(a.session_policy_name)) > 0) &&
      length(trimspace(a.user_name)) > 0
    ])
    error_message = "user attachment session_policy_name (when set) and user_name must be non-blank."
  }

  validation {
    condition = alltrue(flatten([
      for key, a in var.user_attachments : [
        for other_key, o in var.user_attachments :
        key == other_key || upper(replace(trimspace(a.user_name), "\"", "")) != upper(replace(trimspace(o.user_name), "\"", ""))
      ]
    ]))
    error_message = "user_name values must be unique across user_attachments after trimming, stripping quotes and case-folding — a user can have only one session policy."
  }
}
