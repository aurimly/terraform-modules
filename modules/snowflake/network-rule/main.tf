terraform {
  required_providers {
    snowflake = {
      source  = "snowflakedb/snowflake"
      version = ">= 2.23.0"
    }
  }
}

resource "snowflake_network_rule" "network_rule" {
  for_each = var.network_rules

  database   = each.value.database
  schema     = each.value.schema
  name       = each.value.name
  type       = each.value.type
  mode       = each.value.mode
  value_list = each.value.value_list
  comment    = each.value.comment
}
