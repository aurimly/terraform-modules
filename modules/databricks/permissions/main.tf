terraform {
  required_providers {
    databricks = {
      source  = "databricks/databricks"
      version = ">= 1.120.0"
    }
  }
}

locals {
  permissions = {
    for key, p in(var.permissions == null ? {} : var.permissions) : key => {
      object_type = p.object_type == null ? null : upper(p.object_type)
      object_id   = p.object_id
      access_controls = {
        for akey, acl in(p.access_controls == null ? {} : p.access_controls) : akey => {
          principal_type   = acl.principal_type == null ? null : upper(acl.principal_type)
          principal        = acl.principal
          permission_level = acl.permission_level == null ? null : upper(acl.permission_level)
        } if acl != null
      }
    } if p != null
  }
}

resource "databricks_permissions" "this" {
  for_each = local.permissions

  job_id          = each.value.object_type == "JOB" ? each.value.object_id : null
  cluster_id      = each.value.object_type == "CLUSTER" ? each.value.object_id : null
  sql_endpoint_id = each.value.object_type == "SQL_WAREHOUSE" ? each.value.object_id : null

  dynamic "access_control" {
    for_each = each.value.access_controls

    content {
      user_name              = access_control.value.principal_type == "USER" ? access_control.value.principal : null
      group_name             = access_control.value.principal_type == "GROUP" ? access_control.value.principal : null
      service_principal_name = access_control.value.principal_type == "SERVICE_PRINCIPAL" ? access_control.value.principal : null
      permission_level       = access_control.value.permission_level
    }
  }
}
