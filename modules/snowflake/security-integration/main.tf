terraform {
  required_providers {
    snowflake = {
      source  = "snowflakedb/snowflake"
      version = ">= 2.19.0"
    }
  }
}

locals {
  saml2          = { for k, s in var.security_integrations : k => s if try(upper(s.type), "") == "SAML2" }
  scim           = { for k, s in var.security_integrations : k => s if try(upper(s.type), "") == "SCIM" }
  oauth_custom   = { for k, s in var.security_integrations : k => s if try(upper(s.type), "") == "OAUTH_CUSTOM" }
  oauth_partner  = { for k, s in var.security_integrations : k => s if try(upper(s.type), "") == "OAUTH_PARTNER" }
  external_oauth = { for k, s in var.security_integrations : k => s if try(upper(s.type), "") == "EXTERNAL_OAUTH" }
}

resource "snowflake_saml2_integration" "saml2" {
  for_each = local.saml2

  name                                = try(each.value.name, null)
  enabled                             = try(each.value.enabled, null) != null ? tostring(try(each.value.enabled, null)) : null
  comment                             = try(each.value.comment, null)
  saml2_provider                      = try(each.value.saml2.provider, null)
  saml2_issuer                        = try(each.value.saml2.issuer, null)
  saml2_sso_url                       = try(each.value.saml2.sso_url, null)
  saml2_x509_cert                     = try(each.value.saml2.x509_cert, null) != null ? trimspace(try(each.value.saml2.x509_cert, null)) : null
  saml2_enable_sp_initiated           = try(each.value.saml2.enable_sp_initiated, null) != null ? tostring(try(each.value.saml2.enable_sp_initiated, null)) : null
  saml2_force_authn                   = try(each.value.saml2.force_authn, null) != null ? tostring(try(each.value.saml2.force_authn, null)) : null
  saml2_sign_request                  = try(each.value.saml2.sign_request, null) != null ? tostring(try(each.value.saml2.sign_request, null)) : null
  saml2_requested_nameid_format       = try(each.value.saml2.requested_nameid_format, null)
  saml2_post_logout_redirect_url      = try(each.value.saml2.post_logout_redirect_url, null)
  saml2_snowflake_acs_url             = try(each.value.saml2.snowflake_acs_url, null)
  saml2_snowflake_issuer_url          = try(each.value.saml2.snowflake_issuer_url, null)
  saml2_sp_initiated_login_page_label = try(each.value.saml2.sp_initiated_login_page_label, null)
  allowed_user_domains                = try(each.value.saml2.allowed_user_domains, null)
  allowed_email_patterns              = try(each.value.saml2.allowed_email_patterns, null)
}

resource "snowflake_scim_integration" "scim" {
  for_each = local.scim

  name           = try(each.value.name, null)
  enabled        = try(each.value.enabled, null)
  scim_client    = try(each.value.scim.client, null)
  run_as_role    = try(each.value.scim.run_as_role, null)
  network_policy = try(each.value.scim.network_policy, null)
  sync_password  = try(each.value.scim.sync_password, null) != null ? tostring(try(each.value.scim.sync_password, null)) : null
  comment        = try(each.value.comment, null)
}

resource "snowflake_oauth_integration_for_custom_clients" "oauth_custom" {
  for_each = local.oauth_custom

  name                             = try(each.value.name, null)
  enabled                          = try(each.value.enabled, null) != null ? tostring(try(each.value.enabled, null)) : null
  comment                          = try(each.value.comment, null)
  oauth_client_type                = try(each.value.oauth_custom.client_type, null)
  oauth_redirect_uri               = try(each.value.oauth_custom.redirect_uri, null)
  oauth_allow_non_tls_redirect_uri = try(each.value.oauth_custom.allow_non_tls_redirect_uri, null) != null ? tostring(try(each.value.oauth_custom.allow_non_tls_redirect_uri, null)) : null
  oauth_enforce_pkce               = try(each.value.oauth_custom.enforce_pkce, null) != null ? tostring(try(each.value.oauth_custom.enforce_pkce, null)) : null
  oauth_issue_refresh_tokens       = try(each.value.oauth_custom.issue_refresh_tokens, null) != null ? tostring(try(each.value.oauth_custom.issue_refresh_tokens, null)) : null
  oauth_refresh_token_validity     = try(each.value.oauth_custom.refresh_token_validity, null)
  oauth_use_secondary_roles        = try(each.value.oauth_custom.use_secondary_roles, null)
  pre_authorized_roles_list        = try(each.value.oauth_custom.pre_authorized_roles_list, null)
  allowed_roles_list               = try(each.value.oauth_custom.allowed_roles_list, null)
  blocked_roles_list               = try(each.value.oauth_custom.blocked_roles_list, null)
  network_policy                   = try(each.value.oauth_custom.network_policy, null)
  oauth_client_rsa_public_key      = try(each.value.oauth_custom.client_rsa_public_key, null) != null ? trimspace(try(each.value.oauth_custom.client_rsa_public_key, null)) : null
  oauth_client_rsa_public_key_2    = try(each.value.oauth_custom.client_rsa_public_key_2, null) != null ? trimspace(try(each.value.oauth_custom.client_rsa_public_key_2, null)) : null
}

resource "snowflake_oauth_integration_for_partner_applications" "oauth_partner" {
  for_each = local.oauth_partner

  name                         = try(each.value.name, null)
  enabled                      = try(each.value.enabled, null) != null ? tostring(try(each.value.enabled, null)) : null
  comment                      = try(each.value.comment, null)
  oauth_client                 = try(each.value.oauth_partner.client, null)
  oauth_redirect_uri           = try(each.value.oauth_partner.redirect_uri, null)
  oauth_issue_refresh_tokens   = try(each.value.oauth_partner.issue_refresh_tokens, null) != null ? tostring(try(each.value.oauth_partner.issue_refresh_tokens, null)) : null
  oauth_refresh_token_validity = try(each.value.oauth_partner.refresh_token_validity, null)
  oauth_use_secondary_roles    = try(each.value.oauth_partner.use_secondary_roles, null)
  allowed_roles_list           = try(each.value.oauth_partner.allowed_roles_list, null)
  blocked_roles_list           = try(each.value.oauth_partner.blocked_roles_list, null)
}

resource "snowflake_external_oauth_integration" "external_oauth" {
  for_each = local.external_oauth

  name                                            = try(each.value.name, null)
  enabled                                         = try(each.value.enabled, null)
  comment                                         = try(each.value.comment, null)
  external_oauth_type                             = try(each.value.external_oauth.type, null)
  external_oauth_issuer                           = try(each.value.external_oauth.issuer, null)
  external_oauth_snowflake_user_mapping_attribute = try(each.value.external_oauth.snowflake_user_mapping_attribute, null)
  external_oauth_token_user_mapping_claim         = try(each.value.external_oauth.token_user_mapping_claim, null)
  external_oauth_jws_keys_url                     = try(each.value.external_oauth.jws_keys_url, null)
  external_oauth_rsa_public_key                   = try(each.value.external_oauth.rsa_public_key, null) != null ? trimspace(try(each.value.external_oauth.rsa_public_key, null)) : null
  external_oauth_rsa_public_key_2                 = try(each.value.external_oauth.rsa_public_key_2, null) != null ? trimspace(try(each.value.external_oauth.rsa_public_key_2, null)) : null
  external_oauth_blocked_roles_list               = try(each.value.external_oauth.blocked_roles_list, null)
  external_oauth_allowed_roles_list               = try(each.value.external_oauth.allowed_roles_list, null)
  external_oauth_audience_list                    = try(each.value.external_oauth.audience_list, null)
  external_oauth_any_role_mode                    = try(each.value.external_oauth.any_role_mode, null)
  external_oauth_scope_delimiter                  = try(each.value.external_oauth.scope_delimiter, null)
  external_oauth_scope_mapping_attribute          = try(each.value.external_oauth.scope_mapping_attribute, null)
}
