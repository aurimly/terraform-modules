terraform {
  required_providers {
    databricks = {
      source  = "databricks/databricks"
      version = ">= 1.37.0"
    }
  }
}

locals {
  volumes = {
    for key, volume in var.volumes : key => merge(volume, {
      volume_type = upper(volume.volume_type)
    })
  }
}

resource "databricks_volume" "this" {
  for_each = local.volumes

  name             = each.value.name
  catalog_name     = each.value.catalog_name
  schema_name      = each.value.schema_name
  volume_type      = each.value.volume_type
  storage_location = each.value.storage_location
  owner            = each.value.owner
  comment          = each.value.comment
}
