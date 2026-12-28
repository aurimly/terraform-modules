variable "secret_scopes" {
  description = "Map of Databricks-backed secret scopes (databricks_secret_scope) with per-principal ACLs and module-created secret keys, keyed by an arbitrary stable identifier. Secret payloads are supplied separately in secret_values."
  type = map(object({
    name = string
    acls = optional(map(object({
      principal  = string
      permission = string
    })), {})
    secrets = optional(map(object({
      key                     = string
      string_value_wo_version = number
    })), {})
  }))
  default = {}

  validation {
    condition = var.secret_scopes == null ? false : alltrue([
      for k in keys(var.secret_scopes) :
      length(trimspace(k)) > 0 && !strcontains(k, "/")
    ])
    error_message = "Secret scope map keys must be non-empty strings without '/' (used to flatten scope/child keys)."
  }

  validation {
    condition = var.secret_scopes == null ? false : alltrue([
      for s in values(var.secret_scopes) :
      s == null ? false : (
        s.name == null ? false : can(regex("^[A-Za-z0-9_.-]{1,128}$", s.name))
      )
    ])
    error_message = "Each secret scope must set a name matching ^[A-Za-z0-9_.-]{1,128}$ (narrower than the provider regex; excludes @ and /)."
  }

  validation {
    condition = var.secret_scopes == null ? false : length([
      for s in values(var.secret_scopes) :
      s == null ? "" : (s.name == null ? "" : lower(s.name))
      ]) == length(distinct([
        for s in values(var.secret_scopes) :
        s == null ? "" : (s.name == null ? "" : lower(s.name))
    ]))
    error_message = "Secret scope names must be unique case-insensitively within the map."
  }

  validation {
    condition = var.secret_scopes == null ? false : alltrue([
      for s in values(var.secret_scopes) :
      s == null ? false : (
        alltrue([
          for ak in keys(s.acls == null ? {} : s.acls) :
          length(trimspace(ak)) > 0 && !strcontains(ak, "/")
        ]) &&
        alltrue([
          for sk in keys(s.secrets == null ? {} : s.secrets) :
          length(trimspace(sk)) > 0 && !strcontains(sk, "/")
        ])
      )
    ])
    error_message = "ACL and secret map keys must be non-empty strings without '/'; they form flattened scope/child keys."
  }

  validation {
    condition = var.secret_scopes == null ? false : alltrue([
      for s in values(var.secret_scopes) :
      s == null ? false : alltrue([
        for a in values(s.acls == null ? {} : s.acls) :
        a == null ? false : (
          a.principal == null ? false : (
            a.permission == null ? false : (
              length(trimspace(a.principal)) > 0 &&
              contains(["READ", "WRITE", "MANAGE"], upper(a.permission))
            )
          )
        )
      ])
    ])
    error_message = "Each secret ACL entry must set a non-empty principal and permission READ, WRITE or MANAGE (case-insensitive)."
  }

  validation {
    condition = var.secret_scopes == null ? false : alltrue([
      for s in values(var.secret_scopes) :
      s == null ? false : length([
        for a in values(s.acls == null ? {} : s.acls) :
        a == null ? "" : (a.principal == null ? "" : lower(trimspace(a.principal)))
        ]) == length(distinct([
          for a in values(s.acls == null ? {} : s.acls) :
          a == null ? "" : (a.principal == null ? "" : lower(trimspace(a.principal)))
      ]))
    ])
    error_message = "Secret ACL principals must be unique case-insensitively within each scope."
  }

  validation {
    condition = var.secret_scopes == null ? false : alltrue([
      for s in values(var.secret_scopes) :
      s == null ? false : alltrue([
        for sec in values(s.secrets == null ? {} : s.secrets) :
        sec == null ? false : (
          sec.key == null ? false : (
            can(regex("^[A-Za-z0-9_.-]{1,128}$", sec.key)) &&
            (
              sec.string_value_wo_version == null ? false : (
                sec.string_value_wo_version >= 1 &&
                floor(sec.string_value_wo_version) == sec.string_value_wo_version
              )
            )
          )
        )
      ])
    ])
    error_message = "Each secret entry must set a key matching ^[A-Za-z0-9_.-]{1,128}$ and a positive whole string_value_wo_version >= 1."
  }

  validation {
    condition = var.secret_scopes == null ? false : alltrue([
      for s in values(var.secret_scopes) :
      s == null ? false : length([
        for sec in values(s.secrets == null ? {} : s.secrets) :
        sec == null ? "" : (sec.key == null ? "" : lower(sec.key))
        ]) == length(distinct([
          for sec in values(s.secrets == null ? {} : s.secrets) :
          sec == null ? "" : (sec.key == null ? "" : lower(sec.key))
      ]))
    ])
    error_message = "Secret key names must be unique case-insensitively within each scope."
  }
}

variable "secret_values" {
  description = "Sensitive map of secret payloads keyed by `<scope_map_key>/<secret_map_key>`, matching the flattened secret keys in secret_scopes exactly. Passed only to the write-only string_value_wo argument; never stored in resource state."
  type        = map(string)
  default     = {}
  sensitive   = true

  validation {
    condition = var.secret_values == null ? false : alltrue([
      for k in keys(var.secret_values) :
      length(trimspace(k)) > 0
    ])
    error_message = "secret_values map keys must be non-empty strings."
  }

  validation {
    condition = var.secret_values == null ? false : (
      var.secret_scopes == null ? true : (
        alltrue([
          for scope in values(var.secret_scopes) :
          scope == null ? false : (
            scope.secrets == null ? false : alltrue([
              for secret in values(scope.secrets) : secret != null
            ])
          )
          ]) ? (
          length(var.secret_values) == length(flatten([
            for scope_key, scope in var.secret_scopes :
            scope == null ? [] : (scope.secrets == null ? [] : [
              for secret_key, secret in scope.secrets : "${scope_key}/${secret_key}"
            ])
          ])) &&
          alltrue([
            for k in keys(var.secret_values) : contains(flatten([
              for scope_key, scope in var.secret_scopes :
              scope == null ? [] : (scope.secrets == null ? [] : [
                for secret_key, secret in scope.secrets : "${scope_key}/${secret_key}"
              ])
            ]), k)
          ])
        ) : true
      )
    )
    error_message = "secret_values keys must match the flattened secret keys `<scope_map_key>/<secret_map_key>` derived from secret_scopes exactly (missing and extra keys are rejected)."
  }

  validation {
    condition = var.secret_values == null ? false : alltrue([
      for v in values(var.secret_values) :
      v == null ? false : length(v) > 0
    ])
    error_message = "Every secret_values entry must be a non-empty string; values are not trimmed, and empty or null values are rejected."
  }
}
