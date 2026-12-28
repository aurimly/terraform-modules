terraform {
  required_providers {
    databricks = {
      source  = "databricks/databricks"
      version = ">= 1.113.0"
    }
  }
}

resource "databricks_service_principal" "this" {
  for_each = var.service_principals == null ? {} : { for k, sp in var.service_principals : k => sp if sp != null }

  api                      = "account"
  display_name             = each.value.display_name
  application_id           = each.value.application_id
  external_id              = each.value.external_id
  active                   = each.value.active
  disable_as_user_deletion = each.value.disable_as_user_deletion
}
