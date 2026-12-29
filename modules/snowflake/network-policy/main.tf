terraform {
  required_providers {
    snowflake = {
      source  = "snowflakedb/snowflake"
      version = ">= 2.0.0"
    }
  }
}

resource "snowflake_network_policy" "network_policy" {
  for_each = var.network_policies

  name                      = each.value.name
  allowed_ip_list           = each.value.allowed_ip_list
  blocked_ip_list           = each.value.blocked_ip_list
  allowed_network_rule_list = each.value.allowed_network_rule_list
  blocked_network_rule_list = each.value.blocked_network_rule_list
  comment                   = each.value.comment
}
