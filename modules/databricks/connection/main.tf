terraform {
  required_version = ">= 1.11.0"

  required_providers {
    databricks = {
      source  = "databricks/databricks"
      version = ">= 1.143.0"
    }
  }
}

resource "databricks_connection" "this" {
  for_each = var.connections

  name               = each.value.name
  connection_type    = upper(each.value.connection_type)
  parent             = each.value.parent
  comment            = each.value.comment
  properties         = each.value.properties
  read_only          = each.value.read_only
  owner              = each.value.owner
  options            = each.value.options
  options_wo         = each.value.options_wo
  options_wo_version = each.value.options_wo_version

  dynamic "environment_settings" {
    for_each = each.value.environment_settings == null ? [] : [each.value.environment_settings]

    content {
      environment_version = environment_settings.value.environment_version
      java_dependencies   = environment_settings.value.java_dependencies
    }
  }
}
