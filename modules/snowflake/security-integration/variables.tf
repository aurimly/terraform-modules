variable "security_integrations" {
  description = "Map of Snowflake security integrations keyed by an arbitrary stable identifier. The outer value must be a map/object (lists are rejected because reordering would change resource addresses). Type is any so unknown top-level/nested fields are preserved and rejected by key-set validation rather than silently discarded; validations cover allowed keys and common scalar/list fields, while nested attribute types are enforced by the provider schema."
  type        = any
  default     = {}

  validation {
    condition     = try(can(keys(var.security_integrations)) && length(keys(var.security_integrations)) == length(var.security_integrations), false)
    error_message = "security_integrations must be a map/object keyed by stable identifiers — a list is rejected because reordering would change which integration each resource address owns."
  }

  validation {
    condition = alltrue([
      for s in var.security_integrations :
      try(length(setintersection(toset(keys(s)), toset(["name", "type", "comment", "enabled", "saml2", "scim", "oauth_custom", "oauth_partner", "external_oauth"]))) == length(keys(s)), false)
    ])
    error_message = "unknown top-level field in a security integration entry; allowed fields are name, type, comment, enabled, saml2, scim, oauth_custom, oauth_partner and external_oauth."
  }

  validation {
    condition = alltrue([
      for s in var.security_integrations : (
        (try(s.saml2, null) == null ? true : try(length(setintersection(toset(keys(s.saml2)), toset(["provider", "issuer", "sso_url", "x509_cert", "enable_sp_initiated", "force_authn", "sign_request", "requested_nameid_format", "post_logout_redirect_url", "snowflake_acs_url", "snowflake_issuer_url", "sp_initiated_login_page_label", "allowed_user_domains", "allowed_email_patterns"]))) == length(keys(s.saml2)), false)) &&
        (try(s.scim, null) == null ? true : try(length(setintersection(toset(keys(s.scim)), toset(["client", "run_as_role", "network_policy", "sync_password"]))) == length(keys(s.scim)), false)) &&
        (try(s.oauth_custom, null) == null ? true : try(length(setintersection(toset(keys(s.oauth_custom)), toset(["client_type", "redirect_uri", "allow_non_tls_redirect_uri", "enforce_pkce", "issue_refresh_tokens", "refresh_token_validity", "use_secondary_roles", "pre_authorized_roles_list", "allowed_roles_list", "blocked_roles_list", "network_policy", "client_rsa_public_key", "client_rsa_public_key_2"]))) == length(keys(s.oauth_custom)), false)) &&
        (try(s.oauth_partner, null) == null ? true : try(length(setintersection(toset(keys(s.oauth_partner)), toset(["client", "redirect_uri", "issue_refresh_tokens", "refresh_token_validity", "use_secondary_roles", "allowed_roles_list", "blocked_roles_list"]))) == length(keys(s.oauth_partner)), false)) &&
        (try(s.external_oauth, null) == null ? true : try(length(setintersection(toset(keys(s.external_oauth)), toset(["type", "issuer", "snowflake_user_mapping_attribute", "token_user_mapping_claim", "any_role_mode", "audience_list", "jws_keys_url", "rsa_public_key", "rsa_public_key_2", "allowed_roles_list", "blocked_roles_list", "scope_delimiter", "scope_mapping_attribute"]))) == length(keys(s.external_oauth)), false))
      )
    ])
    error_message = "unknown field in a security integration nested block — only the provider attributes mapped for that type are accepted (e.g. oauth_partner has no enforce_pkce, network_policy, allow_non_tls_redirect_uri or pre_authorized_roles_list)."
  }

  validation {
    condition = alltrue([
      for s in var.security_integrations : try(contains(["SAML2", "SCIM", "OAUTH_CUSTOM", "OAUTH_PARTNER", "EXTERNAL_OAUTH"], upper(s.type)), false)
    ])
    error_message = "type must be one of SAML2, SCIM, OAUTH_CUSTOM, OAUTH_PARTNER or EXTERNAL_OAUTH (case-insensitive)."
  }

  validation {
    condition = alltrue([
      for s in var.security_integrations : try(length(trimspace(s.name)) > 0 && can(regex("^[^|.\"]+$", s.name)), false)
    ])
    error_message = "name must be non-empty and must not contain \"|\", \" or . (provider limitation on integration identifiers; values with these characters don't survive apply and break imports)."
  }

  validation {
    condition = alltrue([
      for s in var.security_integrations : try((
        (try(s.saml2, null) != null ? 1 : 0) + (try(s.scim, null) != null ? 1 : 0) +
        (try(s.oauth_custom, null) != null ? 1 : 0) + (try(s.oauth_partner, null) != null ? 1 : 0) +
        (try(s.external_oauth, null) != null ? 1 : 0) == 1
      ), false)
    ])
    error_message = "each security integration must set exactly one type-specific block: saml2, scim, oauth_custom, oauth_partner or external_oauth."
  }

  validation {
    condition = alltrue([
      for s in var.security_integrations : try((
        (upper(s.type) == "SAML2" && s.saml2 != null) ||
        (upper(s.type) == "SCIM" && s.scim != null) ||
        (upper(s.type) == "OAUTH_CUSTOM" && s.oauth_custom != null) ||
        (upper(s.type) == "OAUTH_PARTNER" && s.oauth_partner != null) ||
        (upper(s.type) == "EXTERNAL_OAUTH" && s.external_oauth != null)
      ), false)
    ])
    error_message = "the nested block must match type: SAML2 takes saml2, SCIM takes scim, OAUTH_CUSTOM takes oauth_custom, OAUTH_PARTNER takes oauth_partner, EXTERNAL_OAUTH takes external_oauth."
  }

  validation {
    condition = alltrue([
      for s in var.security_integrations : try((
        (upper(s.type) != "SCIM" && upper(s.type) != "EXTERNAL_OAUTH") || try(s.enabled, null) != null
      ), false)
    ])
    error_message = "enabled is required (true or false) for SCIM and EXTERNAL_OAUTH integrations; for SAML2 and OAuth integrations it is optional and unset falls back to the Snowflake default."
  }

  validation {
    condition = alltrue([
      for key, s in var.security_integrations : alltrue([
        for other_key, o in var.security_integrations :
        key == other_key || try(upper(s.name), "") != try(upper(o.name), "")
      ])
    ])
    error_message = "security integration names must be unique within the account case-insensitively — two entries sharing a name conflict at apply."
  }

  validation {
    condition = alltrue([
      for s in var.security_integrations : try(s.saml2, null) == null ? true : try((
        contains(["OKTA", "ADFS", "CUSTOM"], upper(s.saml2.provider)) &&
        length(trimspace(s.saml2.issuer)) > 0 &&
        length(trimspace(s.saml2.sso_url)) > 0 &&
        length(trimspace(s.saml2.x509_cert)) > 0 &&
        length(trimspace(s.saml2.x509_cert)) % 4 == 0 &&
        can(regex("^[A-Za-z0-9+/]+={0,2}$", trimspace(s.saml2.x509_cert))) &&
        (try(s.saml2.requested_nameid_format, null) == null || contains([
          "urn:oasis:names:tc:SAML:1.1:nameid-format:unspecified",
          "urn:oasis:names:tc:SAML:1.1:nameid-format:emailAddress",
          "urn:oasis:names:tc:SAML:1.1:nameid-format:X509SubjectName",
          "urn:oasis:names:tc:SAML:1.1:nameid-format:WindowsDomainQualifiedName",
          "urn:oasis:names:tc:SAML:2.0:nameid-format:kerberos",
          "urn:oasis:names:tc:SAML:2.0:nameid-format:persistent",
          "urn:oasis:names:tc:SAML:2.0:nameid-format:transient"
        ], s.saml2.requested_nameid_format)) &&
        (try(s.saml2.post_logout_redirect_url, null) == null || length(trimspace(s.saml2.post_logout_redirect_url)) > 0) &&
        (try(s.saml2.snowflake_acs_url, null) == null || length(trimspace(s.saml2.snowflake_acs_url)) > 0) &&
        (try(s.saml2.snowflake_issuer_url, null) == null || length(trimspace(s.saml2.snowflake_issuer_url)) > 0) &&
        (try(s.saml2.sp_initiated_login_page_label, null) == null || length(trimspace(s.saml2.sp_initiated_login_page_label)) > 0) &&
        (try(s.saml2.allowed_user_domains, null) == null || (length(s.saml2.allowed_user_domains) > 0 && alltrue([for v in s.saml2.allowed_user_domains : length(trimspace(v)) > 0]))) &&
        (try(s.saml2.allowed_email_patterns, null) == null || (length(s.saml2.allowed_email_patterns) > 0 && alltrue([for v in s.saml2.allowed_email_patterns : length(trimspace(v)) > 0])))
      ), false)
    ])
    error_message = "saml2 requires provider OKTA, ADFS or CUSTOM (case-insensitive), non-empty issuer and sso_url, x509_cert as single-line padded base64 without PEM headers/newlines (a regex + length check; decoded validity is provider-side), an exact-case requested_nameid_format URN from the provider's seven-value list, non-blank optional strings, and non-empty allowed_user_domains/allowed_email_patterns without blank entries."
  }

  validation {
    condition = alltrue([
      for s in var.security_integrations : try(s.scim, null) == null ? true : try((
        contains(["OKTA", "AZURE", "GENERIC"], upper(s.scim.client)) &&
        length(trimspace(s.scim.run_as_role)) > 0 &&
        (try(s.scim.network_policy, null) == null || length(trimspace(s.scim.network_policy)) > 0) &&
        (upper(s.scim.client) != "AZURE" || try(s.scim.sync_password, null) == null)
      ), false)
    ])
    error_message = "scim requires client OKTA, AZURE or GENERIC (case-insensitive), a non-empty run_as_role, a non-blank network_policy when set, and sync_password must be omitted for AZURE clients."
  }

  validation {
    condition = alltrue([
      for s in var.security_integrations : try(s.oauth_custom, null) == null ? true : try((
        contains(["PUBLIC", "CONFIDENTIAL"], upper(s.oauth_custom.client_type)) &&
        length(trimspace(s.oauth_custom.redirect_uri)) > 0 &&
        (try(s.oauth_custom.refresh_token_validity, null) == null || s.oauth_custom.refresh_token_validity >= 0) &&
        (try(s.oauth_custom.use_secondary_roles, null) == null || contains(["IMPLICIT", "NONE"], upper(s.oauth_custom.use_secondary_roles))) &&
        (try(s.oauth_custom.refresh_token_validity, null) == null || try(s.oauth_custom.issue_refresh_tokens, null) == true) &&
        (try(s.oauth_custom.allowed_roles_list, null) == null || (length(s.oauth_custom.allowed_roles_list) > 0 && (try(s.oauth_custom.use_secondary_roles, null) == null || s.oauth_custom.use_secondary_roles == "NONE"))) &&
        (try(s.oauth_custom.pre_authorized_roles_list, null) == null || (length(s.oauth_custom.pre_authorized_roles_list) > 0 && alltrue([for v in s.oauth_custom.pre_authorized_roles_list : length(trimspace(v)) > 0]))) &&
        (try(s.oauth_custom.allowed_roles_list, null) == null || alltrue([for v in s.oauth_custom.allowed_roles_list : length(trimspace(v)) > 0])) &&
        (try(s.oauth_custom.blocked_roles_list, null) == null || (length(s.oauth_custom.blocked_roles_list) > 0 && alltrue([for v in s.oauth_custom.blocked_roles_list : length(trimspace(v)) > 0]))) &&
        (try(s.oauth_custom.network_policy, null) == null || length(trimspace(s.oauth_custom.network_policy)) > 0) &&
        (try(s.oauth_custom.client_rsa_public_key, null) == null || (length(trimspace(s.oauth_custom.client_rsa_public_key)) > 0 && length(trimspace(s.oauth_custom.client_rsa_public_key)) % 4 == 0 && can(regex("^[A-Za-z0-9+/]+={0,2}$", trimspace(s.oauth_custom.client_rsa_public_key))))) &&
        (try(s.oauth_custom.client_rsa_public_key_2, null) == null || (length(trimspace(s.oauth_custom.client_rsa_public_key_2)) > 0 && length(trimspace(s.oauth_custom.client_rsa_public_key_2)) % 4 == 0 && can(regex("^[A-Za-z0-9+/]+={0,2}$", trimspace(s.oauth_custom.client_rsa_public_key_2)))))
      ), false)
    ])
    error_message = "oauth_custom requires client_type PUBLIC or CONFIDENTIAL, non-empty redirect_uri, refresh_token_validity >= 0 with issue_refresh_tokens = true when set, use_secondary_roles IMPLICIT or NONE, allowed_roles_list only with use_secondary_roles omitted or exact uppercase NONE, non-empty non-blank role lists, non-blank network_policy when set, and RSA public keys as single-line padded base64."
  }

  validation {
    condition = alltrue([
      for s in var.security_integrations : try(s.oauth_partner, null) == null ? true : try((
        contains(["LOOKER", "TABLEAU_DESKTOP", "TABLEAU_SERVER"], upper(s.oauth_partner.client)) &&
        (upper(s.oauth_partner.client) != "LOOKER" || (try(s.oauth_partner.redirect_uri, null) != null && length(trimspace(s.oauth_partner.redirect_uri)) > 0)) &&
        (upper(s.oauth_partner.client) == "LOOKER" || try(s.oauth_partner.redirect_uri, null) == null) &&
        (try(s.oauth_partner.refresh_token_validity, null) == null || s.oauth_partner.refresh_token_validity >= 0) &&
        (try(s.oauth_partner.use_secondary_roles, null) == null || contains(["IMPLICIT", "NONE"], upper(s.oauth_partner.use_secondary_roles))) &&
        (try(s.oauth_partner.refresh_token_validity, null) == null || try(s.oauth_partner.issue_refresh_tokens, null) == true) &&
        (try(s.oauth_partner.allowed_roles_list, null) == null || (length(s.oauth_partner.allowed_roles_list) > 0 && (try(s.oauth_partner.use_secondary_roles, null) == null || s.oauth_partner.use_secondary_roles == "NONE"))) &&
        (try(s.oauth_partner.allowed_roles_list, null) == null || alltrue([for v in s.oauth_partner.allowed_roles_list : length(trimspace(v)) > 0])) &&
        (try(s.oauth_partner.blocked_roles_list, null) == null || (length(s.oauth_partner.blocked_roles_list) > 0 && alltrue([for v in s.oauth_partner.blocked_roles_list : length(trimspace(v)) > 0])))
      ), false)
    ])
    error_message = "oauth_partner requires client LOOKER, TABLEAU_DESKTOP or TABLEAU_SERVER (case-insensitive); redirect_uri is required for LOOKER and rejected for other clients; refresh_token_validity requires issue_refresh_tokens = true; allowed_roles_list requires use_secondary_roles omitted or exact uppercase NONE; role lists must be non-empty without blank entries."
  }

  validation {
    condition = alltrue([
      for s in var.security_integrations : try(s.external_oauth, null) == null ? true : try((
        contains(["OKTA", "AZURE", "PING_FEDERATE", "CUSTOM"], upper(s.external_oauth.type)) &&
        length(trimspace(s.external_oauth.issuer)) > 0 &&
        contains(["LOGIN_NAME", "EMAIL_ADDRESS"], upper(s.external_oauth.snowflake_user_mapping_attribute)) &&
        length(s.external_oauth.token_user_mapping_claim) > 0 &&
        alltrue([for v in s.external_oauth.token_user_mapping_claim : length(trimspace(v)) > 0]) &&
        (try(s.external_oauth.any_role_mode, null) == null || contains(["DISABLE", "ENABLE", "ENABLE_FOR_PRIVILEGE"], upper(s.external_oauth.any_role_mode))) &&
        (try(s.external_oauth.audience_list, null) == null || (length(s.external_oauth.audience_list) > 0 && alltrue([for v in s.external_oauth.audience_list : length(trimspace(v)) > 0]))) &&
        (try(s.external_oauth.jws_keys_url, null) == null || (length(s.external_oauth.jws_keys_url) > 0 && length(s.external_oauth.jws_keys_url) <= 3 && alltrue([for v in s.external_oauth.jws_keys_url : length(trimspace(v)) > 0]))) &&
        ((try(s.external_oauth.jws_keys_url, null) != null ? 1 : 0) + (try(s.external_oauth.rsa_public_key, null) != null ? 1 : 0) == 1) &&
        (try(s.external_oauth.rsa_public_key_2, null) == null || try(s.external_oauth.rsa_public_key, null) != null) &&
        (try(s.external_oauth.jws_keys_url, null) == null || (try(s.external_oauth.rsa_public_key, null) == null && try(s.external_oauth.rsa_public_key_2, null) == null)) &&
        (try(s.external_oauth.rsa_public_key, null) == null || (length(trimspace(s.external_oauth.rsa_public_key)) > 0 && length(trimspace(s.external_oauth.rsa_public_key)) % 4 == 0 && can(regex("^[A-Za-z0-9+/]+={0,2}$", trimspace(s.external_oauth.rsa_public_key))))) &&
        (try(s.external_oauth.rsa_public_key_2, null) == null || (length(trimspace(s.external_oauth.rsa_public_key_2)) > 0 && length(trimspace(s.external_oauth.rsa_public_key_2)) % 4 == 0 && can(regex("^[A-Za-z0-9+/]+={0,2}$", trimspace(s.external_oauth.rsa_public_key_2))))) &&
        (try(s.external_oauth.allowed_roles_list, null) == null || (length(s.external_oauth.allowed_roles_list) > 0 && alltrue([for v in s.external_oauth.allowed_roles_list : length(trimspace(v)) > 0]))) &&
        (try(s.external_oauth.blocked_roles_list, null) == null || (length(s.external_oauth.blocked_roles_list) > 0 && alltrue([for v in s.external_oauth.blocked_roles_list : length(trimspace(v)) > 0]))) &&
        (try(s.external_oauth.allowed_roles_list, null) == null || try(s.external_oauth.blocked_roles_list, null) == null) &&
        (try(s.external_oauth.scope_delimiter, null) == null || (upper(s.external_oauth.type) == "CUSTOM" && length(s.external_oauth.scope_delimiter) > 0)) &&
        (try(s.external_oauth.scope_mapping_attribute, null) == null || length(trimspace(s.external_oauth.scope_mapping_attribute)) > 0)
      ), false)
    ])
    error_message = "external_oauth requires type OKTA/AZURE/PING_FEDERATE/CUSTOM, non-empty issuer and token_user_mapping_claim entries, snowflake_user_mapping_attribute LOGIN_NAME or EMAIL_ADDRESS, exactly one of jws_keys_url (non-empty, max 3 URLs) or primary rsa_public_key (single-line padded base64; key 2 only alongside key 1), never JWS URLs with RSA keys, allowed_roles_list XOR blocked_roles_list, scope_delimiter only with CUSTOM, and non-blank optional strings."
  }
}
