terraform {
  required_providers {
    databricks = {
      source  = "databricks/databricks"
      version = ">= 1.113.0"
    }
  }
}

resource "databricks_user" "this" {
  for_each = var.users == null ? {} : { for k, u in var.users : k => u if u != null }

  api                      = "account"
  user_name                = each.value.user_name
  display_name             = each.value.display_name
  external_id              = each.value.external_id
  active                   = each.value.active
  disable_as_user_deletion = each.value.disable_as_user_deletion
}
