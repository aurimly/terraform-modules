terraform {
  required_providers {
    snowflake = {
      source  = "snowflakedb/snowflake"
      version = ">= 2.18.0"
    }
  }
}

locals {
  account_attachment_policy = {
    for k, a in var.account_attachments :
    k => a.password_policy_key != null ? snowflake_password_policy.password_policy[a.password_policy_key].fully_qualified_name : a.password_policy_name
  }

  user_attachment_policy = {
    for k, a in var.user_attachments :
    k => a.password_policy_key != null ? snowflake_password_policy.password_policy[a.password_policy_key].fully_qualified_name : a.password_policy_name
  }
}

resource "snowflake_password_policy" "password_policy" {
  for_each = var.password_policies

  database             = each.value.database
  schema               = each.value.schema
  name                 = each.value.name
  comment              = each.value.comment
  min_length           = each.value.min_length
  max_length           = each.value.max_length
  min_upper_case_chars = each.value.min_upper_case_chars
  min_lower_case_chars = each.value.min_lower_case_chars
  min_numeric_chars    = each.value.min_numeric_chars
  min_special_chars    = each.value.min_special_chars
  min_age_days         = each.value.min_age_days
  max_age_days         = each.value.max_age_days
  max_retries          = each.value.max_retries
  lockout_time_mins    = each.value.lockout_time_mins
  history              = each.value.history
}

resource "snowflake_account_password_policy_attachment" "account" {
  for_each = var.account_attachments

  password_policy = local.account_attachment_policy[each.key]
}

resource "snowflake_user_password_policy_attachment" "user" {
  for_each = var.user_attachments

  password_policy_name = local.user_attachment_policy[each.key]
  user_name            = each.value.user_name
}
