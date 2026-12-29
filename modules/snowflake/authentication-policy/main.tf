terraform {
  required_providers {
    snowflake = {
      source  = "snowflakedb/snowflake"
      version = ">= 2.23.0"
    }
  }
}

locals {
  account_attachment_policy = {
    for k, a in var.account_attachments :
    k => a.authentication_policy_key != null ? snowflake_authentication_policy.authentication_policy[a.authentication_policy_key].fully_qualified_name : a.authentication_policy_name
  }

  user_attachment_policy = {
    for k, a in var.user_attachments :
    k => a.authentication_policy_key != null ? snowflake_authentication_policy.authentication_policy[a.authentication_policy_key].fully_qualified_name : a.authentication_policy_name
  }
}

resource "snowflake_authentication_policy" "authentication_policy" {
  for_each = var.authentication_policies

  database               = each.value.database
  schema                 = each.value.schema
  name                   = each.value.name
  comment                = each.value.comment
  authentication_methods = each.value.authentication_methods
  mfa_enrollment         = each.value.mfa_enrollment
  client_types           = each.value.client_types
  security_integrations  = each.value.security_integrations

  dynamic "client_policy" {
    for_each = each.value.client_policy != null ? each.value.client_policy : []
    content {
      client_type     = client_policy.value.client_type
      minimum_version = client_policy.value.minimum_version
    }
  }

  dynamic "mfa_policy" {
    for_each = each.value.mfa_policy != null ? [each.value.mfa_policy] : []
    content {
      allowed_methods                        = mfa_policy.value.allowed_methods
      enforce_mfa_on_external_authentication = mfa_policy.value.enforce_mfa_on_external_authentication
    }
  }

  dynamic "pat_policy" {
    for_each = each.value.pat_policy != null ? [each.value.pat_policy] : []
    content {
      default_expiry_in_days                     = pat_policy.value.default_expiry_in_days
      max_expiry_in_days                         = pat_policy.value.max_expiry_in_days
      require_role_restriction_for_service_users = pat_policy.value.require_role_restriction_for_service_users != null ? tostring(pat_policy.value.require_role_restriction_for_service_users) : null
      require_role_restriction_for_person_users  = pat_policy.value.require_role_restriction_for_person_users != null ? tostring(pat_policy.value.require_role_restriction_for_person_users) : null
      blocked_roles_list                         = pat_policy.value.blocked_roles_list
      network_policy_evaluation                  = pat_policy.value.network_policy_evaluation
    }
  }

  dynamic "workload_identity_policy" {
    for_each = each.value.workload_identity_policy != null ? [each.value.workload_identity_policy] : []
    content {
      allowed_providers     = workload_identity_policy.value.allowed_providers
      allowed_aws_accounts  = workload_identity_policy.value.allowed_aws_accounts
      allowed_azure_issuers = workload_identity_policy.value.allowed_azure_issuers
      allowed_oidc_issuers  = workload_identity_policy.value.allowed_oidc_issuers
    }
  }
}

resource "snowflake_account_authentication_policy_attachment" "account" {
  for_each = var.account_attachments

  authentication_policy = local.account_attachment_policy[each.key]
  for_all_person_users  = upper(each.value.scope) == "PERSON_USERS" ? true : null
  for_all_service_users = upper(each.value.scope) == "SERVICE_USERS" ? true : null
}

resource "snowflake_user_authentication_policy_attachment" "user" {
  for_each = var.user_attachments

  authentication_policy_name = local.user_attachment_policy[each.key]
  user_name                  = each.value.user_name
}
