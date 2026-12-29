variable "password_policies" {
  description = "Map of Snowflake password policies keyed by an arbitrary identifier. Each entry creates one snowflake_password_policy."
  type = map(object({
    database             = string
    schema               = string
    name                 = string
    comment              = optional(string)
    min_length           = optional(number)
    max_length           = optional(number)
    min_upper_case_chars = optional(number)
    min_lower_case_chars = optional(number)
    min_numeric_chars    = optional(number)
    min_special_chars    = optional(number)
    min_age_days         = optional(number)
    max_age_days         = optional(number)
    max_retries          = optional(number)
    lockout_time_mins    = optional(number)
    history              = optional(number)
  }))
  default = {}

  validation {
    condition = alltrue([
      for p in var.password_policies :
      length(trimspace(p.database)) > 0 && length(trimspace(p.schema)) > 0 && length(trimspace(p.name)) > 0 &&
      can(regex("^[^|.\"]+$", p.database)) && can(regex("^[^|.\"]+$", p.schema)) && can(regex("^[^|.\"]+$", p.name))
    ])
    error_message = "database, schema and name must be non-empty and must not contain \"|\", \" or . (provider limitation on identifiers; values with these characters don't survive apply and break imports)."
  }

  validation {
    condition = alltrue(flatten([
      for key, p in var.password_policies : [
        for other_key, o in var.password_policies :
        key == other_key || upper(p.database) != upper(o.database) || upper(p.schema) != upper(o.schema) || upper(p.name) != upper(o.name)
      ]
    ]))
    error_message = "password policy (database, schema, name) triples must be unique case-insensitively — two entries sharing a triple conflict at apply."
  }

  validation {
    condition = alltrue([
      for p in var.password_policies :
      (p.min_length == null || p.min_length >= 1) &&
      (p.max_length == null || p.max_length >= 1) &&
      (p.min_upper_case_chars == null || p.min_upper_case_chars >= 0) &&
      (p.min_lower_case_chars == null || p.min_lower_case_chars >= 0) &&
      (p.min_numeric_chars == null || p.min_numeric_chars >= 0) &&
      (p.min_special_chars == null || p.min_special_chars >= 0) &&
      (p.min_age_days == null || p.min_age_days >= 0) &&
      (p.max_age_days == null || p.max_age_days >= 0) &&
      (p.max_retries == null || p.max_retries >= 1) &&
      (p.lockout_time_mins == null || p.lockout_time_mins >= 1) &&
      (p.history == null || p.history >= 0)
    ])
    error_message = "numeric bounds: min_length/max_length >= 1; min_*_chars, min_age_days, max_age_days and history >= 0; max_retries and lockout_time_mins >= 1."
  }

  validation {
    condition = alltrue([
      for p in var.password_policies :
      p.max_length == null || p.min_length == null || p.max_length >= p.min_length
    ])
    error_message = "max_length must be greater than or equal to min_length when both are set."
  }

  validation {
    condition = alltrue([
      for p in var.password_policies :
      p.max_length == null || p.min_length == null || p.min_upper_case_chars == null || p.min_lower_case_chars == null ||
      p.max_length >= p.min_length + p.min_upper_case_chars + p.min_lower_case_chars
    ])
    error_message = "max_length must be >= min_length + min_upper_case_chars + min_lower_case_chars when all four are set (Snowflake's own defaults may still reject other combinations)."
  }
}

variable "account_attachments" {
  description = "Map of account-level password policy attachments keyed by an arbitrary identifier. At most one entry is allowed (the account has one password policy)."
  type = map(object({
    password_policy_key  = optional(string)
    password_policy_name = optional(string)
  }))
  default = {}

  validation {
    condition     = length(var.account_attachments) <= 1
    error_message = "account_attachments allows at most one entry — Snowflake supports one account-wide password policy."
  }

  validation {
    condition = alltrue([
      for a in var.account_attachments :
      (a.password_policy_key != null ? 1 : 0) + (a.password_policy_name != null ? 1 : 0) == 1
    ])
    error_message = "each account attachment must set exactly one of password_policy_key or password_policy_name."
  }

  validation {
    condition = alltrue([
      for a in var.account_attachments :
      a.password_policy_key == null || contains(keys(var.password_policies), a.password_policy_key)
    ])
    error_message = "account attachment password_policy_key must name an entry of var.password_policies."
  }

  validation {
    condition = alltrue([
      for a in var.account_attachments :
      a.password_policy_name == null || length(trimspace(a.password_policy_name)) > 0
    ])
    error_message = "account attachment password_policy_name must be non-blank when set."
  }
}

variable "user_attachments" {
  description = "Map of per-user password policy attachments keyed by an arbitrary identifier. Each entry creates one snowflake_user_password_policy_attachment."
  type = map(object({
    password_policy_key  = optional(string)
    password_policy_name = optional(string)
    user_name            = string
  }))
  default = {}

  validation {
    condition = alltrue([
      for a in var.user_attachments :
      (a.password_policy_key != null ? 1 : 0) + (a.password_policy_name != null ? 1 : 0) == 1
    ])
    error_message = "each user attachment must set exactly one of password_policy_key or password_policy_name."
  }

  validation {
    condition = alltrue([
      for a in var.user_attachments :
      a.password_policy_key == null || contains(keys(var.password_policies), a.password_policy_key)
    ])
    error_message = "user attachment password_policy_key must name an entry of var.password_policies."
  }

  validation {
    condition = alltrue([
      for a in var.user_attachments :
      (a.password_policy_name == null || length(trimspace(a.password_policy_name)) > 0) &&
      length(trimspace(a.user_name)) > 0
    ])
    error_message = "user attachment password_policy_name (when set) and user_name must be non-blank."
  }

  validation {
    condition = alltrue(flatten([
      for key, a in var.user_attachments : [
        for other_key, o in var.user_attachments :
        key == other_key || upper(replace(trimspace(a.user_name), "\"", "")) != upper(replace(trimspace(o.user_name), "\"", ""))
      ]
    ]))
    error_message = "user_name values must be unique across user_attachments after trimming, stripping quotes and case-folding — a user can have only one password policy."
  }
}
