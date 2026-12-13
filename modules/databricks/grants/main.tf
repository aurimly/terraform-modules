terraform {
  required_providers {
    databricks = {
      source  = "databricks/databricks"
      version = ">= 1.40.0"
    }
  }
}

locals {
  grants = {
    for k, g in var.grants : k => merge(g, {
      securable_type = upper(g.securable_type)
    })
  }
}

resource "databricks_grants" "this" {
  for_each = local.grants

  metastore          = each.value.securable_type == "METASTORE" ? each.value.securable : null
  catalog            = each.value.securable_type == "CATALOG" ? each.value.securable : null
  schema             = each.value.securable_type == "SCHEMA" ? each.value.securable : null
  table              = each.value.securable_type == "TABLE" ? each.value.securable : null
  volume             = each.value.securable_type == "VOLUME" ? each.value.securable : null
  external_location  = each.value.securable_type == "EXTERNAL_LOCATION" ? each.value.securable : null
  storage_credential = each.value.securable_type == "STORAGE_CREDENTIAL" ? each.value.securable : null
  share              = each.value.securable_type == "SHARE" ? each.value.securable : null
  recipient          = each.value.securable_type == "RECIPIENT" ? each.value.securable : null
  function           = each.value.securable_type == "FUNCTION" ? each.value.securable : null
  model              = each.value.securable_type == "MODEL" ? each.value.securable : null

  dynamic "grant" {
    for_each = each.value.principals

    content {
      principal  = grant.key
      privileges = grant.value
    }
  }
}
