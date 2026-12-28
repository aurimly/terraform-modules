terraform {
  required_providers {
    databricks = {
      source  = "databricks/databricks"
      version = ">= 1.113.0"
    }
  }
}

resource "databricks_group" "this" {
  for_each = var.groups == null ? {} : { for k, g in var.groups : k => g if g != null }

  api          = "account"
  display_name = each.value.display_name
  external_id  = each.value.external_id
}
