variable "authentication_policies" {
  description = "Map of Snowflake authentication policies keyed by an arbitrary identifier. Each entry creates one snowflake_authentication_policy."
  type = map(object({
    database               = string
    schema                 = string
    name                   = string
    comment                = optional(string)
    authentication_methods = optional(list(string))
    mfa_enrollment         = optional(string)
    client_types           = optional(list(string))
    security_integrations  = optional(list(string))
    client_policy = optional(list(object({
      client_type     = string
      minimum_version = string
    })))
    mfa_policy = optional(object({
      allowed_methods                        = optional(list(string))
      enforce_mfa_on_external_authentication = optional(string)
    }))
    pat_policy = optional(object({
      default_expiry_in_days                     = optional(number)
      max_expiry_in_days                         = optional(number)
      require_role_restriction_for_service_users = optional(bool)
      require_role_restriction_for_person_users  = optional(bool)
      blocked_roles_list                         = optional(list(string))
      network_policy_evaluation                  = optional(string)
    }))
    workload_identity_policy = optional(object({
      allowed_providers     = optional(list(string))
      allowed_aws_accounts  = optional(list(string))
      allowed_azure_issuers = optional(list(string))
      allowed_oidc_issuers  = optional(list(string))
    }))
  }))
  default = {}

  validation {
    condition = alltrue([
      for p in var.authentication_policies :
      length(trimspace(p.database)) > 0 && length(trimspace(p.schema)) > 0 && length(trimspace(p.name)) > 0 &&
      can(regex("^[^|.\"]+$", p.database)) && can(regex("^[^|.\"]+$", p.schema)) && can(regex("^[^|.\"]+$", p.name))
    ])
    error_message = "database, schema and name must be non-empty and must not contain \"|\", \" or . (provider limitation on identifiers; values with these characters don't survive apply and break imports)."
  }

  validation {
    condition = alltrue(flatten([
      for key, p in var.authentication_policies : [
        for other_key, o in var.authentication_policies :
        key == other_key || upper(p.database) != upper(o.database) || upper(p.schema) != upper(o.schema) || upper(p.name) != upper(o.name)
      ]
    ]))
    error_message = "authentication policy (database, schema, name) triples must be unique case-insensitively — two entries sharing a triple conflict at apply."
  }

  validation {
    condition = alltrue([
      for p in var.authentication_policies : p.authentication_methods == null ? true : (
        length(p.authentication_methods) > 0 &&
        alltrue([for m in p.authentication_methods : contains(["ALL", "SAML", "PASSWORD", "OAUTH", "KEYPAIR", "PROGRAMMATIC_ACCESS_TOKEN", "WORKLOAD_IDENTITY"], upper(m))])
      )
    ])
    error_message = "authentication_methods must be a non-empty list of ALL, SAML, PASSWORD, OAUTH, KEYPAIR, PROGRAMMATIC_ACCESS_TOKEN or WORKLOAD_IDENTITY (case-insensitive)."
  }

  validation {
    condition = alltrue([
      for p in var.authentication_policies : p.client_types == null ? true : alltrue([for c in p.client_types : contains(["ALL", "SNOWFLAKE_UI", "DRIVERS", "SNOWSQL", "SNOWFLAKE_CLI"], upper(c))])
    ])
    error_message = "client_types must contain only ALL, SNOWFLAKE_UI, DRIVERS, SNOWSQL or SNOWFLAKE_CLI (case-insensitive); an empty list is accepted as unset."
  }

  validation {
    condition = alltrue([
      for p in var.authentication_policies : p.mfa_enrollment == null || contains(["REQUIRED", "REQUIRED_PASSWORD_ONLY", "OPTIONAL"], upper(p.mfa_enrollment))
    ])
    error_message = "mfa_enrollment must be REQUIRED, REQUIRED_PASSWORD_ONLY or OPTIONAL (case-insensitive)."
  }

  validation {
    condition = alltrue([
      for p in var.authentication_policies : p.mfa_enrollment == null || upper(p.mfa_enrollment) != "REQUIRED" || p.client_types == null || length(p.client_types) == 0 || contains([for c in p.client_types : upper(c)], "SNOWFLAKE_UI") || contains([for c in p.client_types : upper(c)], "ALL")
    ])
    error_message = "mfa_enrollment = REQUIRED requires client_types to include SNOWFLAKE_UI or ALL when client_types is non-empty (omit client_types or pass [] to use the Snowflake default)."
  }

  validation {
    condition = alltrue([
      for p in var.authentication_policies : p.security_integrations == null ? true : (
        length(p.security_integrations) > 0 &&
        alltrue([for s in p.security_integrations : length(trimspace(s)) > 0]) &&
        (p.authentication_methods == null || contains([for m in p.authentication_methods : upper(m)], "ALL") || contains([for m in p.authentication_methods : upper(m)], "SAML") || contains([for m in p.authentication_methods : upper(m)], "OAUTH"))
      )
    ])
    error_message = "security_integrations must be a non-empty list without blank entries and is only effective when authentication_methods is unset or includes SAML, OAUTH or ALL — reject the misconfiguration instead of silently ignoring it."
  }

  validation {
    condition = alltrue([
      for p in var.authentication_policies : p.client_policy == null ? true : (
        length(p.client_policy) > 0 && (
          p.client_types == null || length(p.client_types) == 0 ||
          contains([for c in p.client_types : upper(c)], "ALL") ||
          contains([for c in p.client_types : upper(c)], "DRIVERS")
        )
      )
    ])
    error_message = "client_policy is only allowed when client_types is unset/empty or contains ALL or DRIVERS."
  }

  validation {
    condition = alltrue([
      for p in var.authentication_policies : p.client_policy == null ? true : alltrue([
        for cp in p.client_policy :
        contains(["JDBC_DRIVER", "ODBC_DRIVER", "PYTHON_DRIVER", "JAVASCRIPT_DRIVER", "C_DRIVER", "GO_DRIVER", "PHP_DRIVER", "DOTNET_DRIVER", "SQL_API", "SNOWPIPE_STREAMING_CLIENT_SDK", "PY_CORE", "SPROC_PYTHON", "PYTHON_SNOWPARK", "SQL_ALCHEMY", "SNOWPARK", "SNOWFLAKE_CLIENT"], upper(cp.client_type)) &&
        length(trimspace(cp.minimum_version)) > 0
      ])
    ])
    error_message = "client_policy entries need a valid provider client/driver type (16 values) and a non-empty minimum_version."
  }

  validation {
    condition = alltrue([
      for p in var.authentication_policies : p.client_policy == null ? true : (
        length(distinct([for cp in p.client_policy : upper(cp.client_type)])) == length(p.client_policy)
      )
    ])
    error_message = "client_policy client_type values must be unique within a policy case-insensitively."
  }

  validation {
    condition = alltrue([
      for p in var.authentication_policies : p.mfa_policy == null ? true : (
        (p.mfa_policy.allowed_methods != null || p.mfa_policy.enforce_mfa_on_external_authentication != null) &&
        (p.mfa_policy.enforce_mfa_on_external_authentication == null || contains(["ALL", "NONE"], upper(p.mfa_policy.enforce_mfa_on_external_authentication))) &&
        (p.mfa_policy.allowed_methods == null || (length(p.mfa_policy.allowed_methods) > 0 && alltrue([for m in p.mfa_policy.allowed_methods : contains(["ALL", "PASSKEY", "TOTP", "OTP", "DUO"], m)])))
      )
    ])
    error_message = "mfa_policy must set at least one of allowed_methods or enforce_mfa_on_external_authentication (ALL or NONE); allowed_methods must be non-empty and UPPERCASE enum values (the provider nested set is case-sensitive)."
  }

  validation {
    condition = alltrue([
      for p in var.authentication_policies : p.pat_policy == null ? true : (
        (p.pat_policy.default_expiry_in_days != null || p.pat_policy.max_expiry_in_days != null || p.pat_policy.require_role_restriction_for_service_users != null || p.pat_policy.require_role_restriction_for_person_users != null || p.pat_policy.blocked_roles_list != null || p.pat_policy.network_policy_evaluation != null) &&
        (p.pat_policy.default_expiry_in_days == null || p.pat_policy.default_expiry_in_days >= 1) &&
        (p.pat_policy.max_expiry_in_days == null || p.pat_policy.max_expiry_in_days >= 1) &&
        (p.pat_policy.network_policy_evaluation == null || contains(["ENFORCED_REQUIRED", "ENFORCED_NOT_REQUIRED", "NOT_ENFORCED"], upper(p.pat_policy.network_policy_evaluation))) &&
        (p.pat_policy.blocked_roles_list == null || (length(p.pat_policy.blocked_roles_list) > 0 && alltrue([for r in p.pat_policy.blocked_roles_list : length(trimspace(r)) > 0])))
      )
    ])
    error_message = "pat_policy must set at least one field; expiry days must be >= 1; network_policy_evaluation must be ENFORCED_REQUIRED, ENFORCED_NOT_REQUIRED or NOT_ENFORCED (case-insensitive); blocked_roles_list must be non-empty without blank entries."
  }

  validation {
    condition = alltrue([
      for p in var.authentication_policies : p.workload_identity_policy == null ? true : (
        (p.workload_identity_policy.allowed_providers != null || p.workload_identity_policy.allowed_aws_accounts != null || p.workload_identity_policy.allowed_azure_issuers != null || p.workload_identity_policy.allowed_oidc_issuers != null) &&
        (p.workload_identity_policy.allowed_providers == null || (length(p.workload_identity_policy.allowed_providers) > 0 && alltrue([for v in p.workload_identity_policy.allowed_providers : contains(["ALL", "AWS", "AZURE", "GCP", "OIDC"], v)]))) &&
        (p.workload_identity_policy.allowed_aws_accounts == null || (length(p.workload_identity_policy.allowed_aws_accounts) > 0 && alltrue([for v in p.workload_identity_policy.allowed_aws_accounts : length(trimspace(v)) > 0]))) &&
        (p.workload_identity_policy.allowed_azure_issuers == null || (length(p.workload_identity_policy.allowed_azure_issuers) > 0 && alltrue([for v in p.workload_identity_policy.allowed_azure_issuers : length(trimspace(v)) > 0]))) &&
        (p.workload_identity_policy.allowed_oidc_issuers == null || (length(p.workload_identity_policy.allowed_oidc_issuers) > 0 && alltrue([for v in p.workload_identity_policy.allowed_oidc_issuers : length(trimspace(v)) > 0])))
      )
    ])
    error_message = "workload_identity_policy must set at least one field; allowed_providers must be non-empty UPPERCASE values among ALL, AWS, AZURE, GCP or OIDC (provider nested set is case-sensitive); account/issuer lists must be non-empty without blank entries."
  }
}

variable "account_attachments" {
  description = "Map of account-level authentication policy attachments keyed by an arbitrary identifier. Each entry creates one snowflake_account_authentication_policy_attachment; scopes ACCOUNT, PERSON_USERS and SERVICE_USERS are unique across the map."
  type = map(object({
    authentication_policy_key  = optional(string)
    authentication_policy_name = optional(string)
    scope                      = string
  }))
  default = {}

  validation {
    condition = alltrue([
      for a in var.account_attachments : contains(["ACCOUNT", "PERSON_USERS", "SERVICE_USERS"], upper(a.scope))
    ])
    error_message = "account attachment scope is required and must be ACCOUNT, PERSON_USERS or SERVICE_USERS (case-insensitive) — an explicit scope prevents a typos from silently widening to account-wide."
  }

  validation {
    condition = alltrue([
      for a in var.account_attachments :
      (a.authentication_policy_key != null ? 1 : 0) + (a.authentication_policy_name != null ? 1 : 0) == 1
    ])
    error_message = "each account attachment must set exactly one of authentication_policy_key or authentication_policy_name."
  }

  validation {
    condition = alltrue([
      for a in var.account_attachments :
      a.authentication_policy_key == null || contains(keys(var.authentication_policies), a.authentication_policy_key)
    ])
    error_message = "account attachment authentication_policy_key must name an entry of var.authentication_policies."
  }

  validation {
    condition = alltrue([
      for a in var.account_attachments :
      a.authentication_policy_name == null || length(trimspace(a.authentication_policy_name)) > 0
    ])
    error_message = "account attachment authentication_policy_name must be non-blank when set."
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
  description = "Map of per-user authentication policy attachments keyed by an arbitrary identifier. Each entry creates one snowflake_user_authentication_policy_attachment."
  type = map(object({
    authentication_policy_key  = optional(string)
    authentication_policy_name = optional(string)
    user_name                  = string
  }))
  default = {}

  validation {
    condition = alltrue([
      for a in var.user_attachments :
      (a.authentication_policy_key != null ? 1 : 0) + (a.authentication_policy_name != null ? 1 : 0) == 1
    ])
    error_message = "each user attachment must set exactly one of authentication_policy_key or authentication_policy_name."
  }

  validation {
    condition = alltrue([
      for a in var.user_attachments :
      a.authentication_policy_key == null || contains(keys(var.authentication_policies), a.authentication_policy_key)
    ])
    error_message = "user attachment authentication_policy_key must name an entry of var.authentication_policies."
  }

  validation {
    condition = alltrue([
      for a in var.user_attachments :
      (a.authentication_policy_name == null || length(trimspace(a.authentication_policy_name)) > 0) &&
      length(trimspace(a.user_name)) > 0
    ])
    error_message = "user attachment authentication_policy_name (when set) and user_name must be non-blank."
  }

  validation {
    condition = alltrue(flatten([
      for key, a in var.user_attachments : [
        for other_key, o in var.user_attachments :
        key == other_key || upper(replace(trimspace(a.user_name), "\"", "")) != upper(replace(trimspace(o.user_name), "\"", ""))
      ]
    ]))
    error_message = "user_name values must be unique across user_attachments after trimming, stripping quotes and case-folding — a user can have only one authentication policy."
  }
}
