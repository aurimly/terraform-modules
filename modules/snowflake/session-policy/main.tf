terraform {
  required_providers {
    snowflake = {
      source  = "snowflakedb/snowflake"
      version = ">= 2.20.0"
    }
  }
}

locals {
  account_attachment_policy = {
    for k, a in var.account_attachments :
    k => a.session_policy_key != null ? snowflake_session_policy.session_policy[a.session_policy_key].fully_qualified_name : a.session_policy_name
  }

  user_attachment_policy = {
    for k, a in var.user_attachments :
    k => a.session_policy_key != null ? snowflake_session_policy.session_policy[a.session_policy_key].fully_qualified_name : a.session_policy_name
  }
}

resource "snowflake_session_policy" "session_policy" {
  for_each = var.session_policies

  database                     = each.value.database
  schema                       = each.value.schema
  name                         = each.value.name
  comment                      = each.value.comment
  session_idle_timeout_mins    = each.value.session_idle_timeout_mins
  session_ui_idle_timeout_mins = each.value.session_ui_idle_timeout_mins

  dynamic "allowed_secondary_roles" {
    for_each = each.value.allowed_secondary_roles != null ? [each.value.allowed_secondary_roles] : []
    content {
      all   = allowed_secondary_roles.value.all == true ? true : null
      none  = allowed_secondary_roles.value.none == true ? true : null
      roles = allowed_secondary_roles.value.roles
    }
  }

  dynamic "blocked_secondary_roles" {
    for_each = each.value.blocked_secondary_roles != null ? [each.value.blocked_secondary_roles] : []
    content {
      all   = blocked_secondary_roles.value.all == true ? true : null
      none  = blocked_secondary_roles.value.none == true ? true : null
      roles = blocked_secondary_roles.value.roles
    }
  }
}

resource "snowflake_account_session_policy_attachment" "account" {
  for_each = var.account_attachments

  session_policy_name   = local.account_attachment_policy[each.key]
  for_all_person_users  = upper(each.value.scope) == "PERSON_USERS" ? true : null
  for_all_service_users = upper(each.value.scope) == "SERVICE_USERS" ? true : null
}

resource "snowflake_user_session_policy_attachment" "user" {
  for_each = var.user_attachments

  session_policy_name = local.user_attachment_policy[each.key]
  user_name           = each.value.user_name
}
