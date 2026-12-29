terraform {
  required_providers {
    snowflake = {
      source  = "snowflakedb/snowflake"
      version = ">= 2.0.0"
    }
  }
}

resource "snowflake_masking_policy" "masking_policy" {
  for_each = var.masking_policies

  database              = each.value.database
  schema                = each.value.schema
  name                  = each.value.name
  body                  = each.value.body
  return_data_type      = each.value.return_data_type
  exempt_other_policies = each.value.exempt_other_policies != null ? tostring(each.value.exempt_other_policies) : null
  comment               = each.value.comment

  dynamic "argument" {
    for_each = each.value.argument
    content {
      name = argument.value.name
      type = argument.value.type
    }
  }
}
