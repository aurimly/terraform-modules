terraform {
  required_providers {
    snowflake = {
      source  = "snowflakedb/snowflake"
      version = ">= 2.0.0"
    }
  }
}

resource "snowflake_row_access_policy" "row_access_policy" {
  for_each = var.row_access_policies

  database = each.value.database
  schema   = each.value.schema
  name     = each.value.name
  body     = each.value.body
  comment  = each.value.comment

  dynamic "argument" {
    for_each = each.value.argument
    content {
      name = argument.value.name
      type = argument.value.type
    }
  }
}
