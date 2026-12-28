terraform {
  required_version = ">= 1.11.0"

  required_providers {
    databricks = {
      source  = "databricks/databricks"
      version = ">= 1.135.0"
    }
  }
}

locals {
  scopes = {
    for key, scope in(var.secret_scopes == null ? {} : var.secret_scopes) : key => merge(scope, {
      acls    = scope.acls == null ? {} : scope.acls
      secrets = scope.secrets == null ? {} : scope.secrets
    }) if scope != null
  }

  acl_entries = {
    for entry in flatten([
      for scope_key, scope in local.scopes : [
        for acl_key, acl in scope.acls : {
          key        = "${scope_key}/${acl_key}"
          scope_key  = scope_key
          principal  = acl.principal
          permission = acl.permission == null ? null : upper(acl.permission)
        } if acl != null
      ]
    ]) : entry.key => entry
  }

  secret_entries = {
    for entry in flatten([
      for scope_key, scope in local.scopes : [
        for secret_key, secret in scope.secrets : {
          key        = "${scope_key}/${secret_key}"
          scope_key  = scope_key
          secret_key = secret.key
          version    = secret.string_value_wo_version
        } if secret != null
      ]
    ]) : entry.key => entry
  }
}

resource "databricks_secret_scope" "this" {
  for_each = local.scopes

  name = each.value.name
}

resource "databricks_secret_acl" "this" {
  for_each = local.acl_entries

  scope      = databricks_secret_scope.this[each.value.scope_key].name
  principal  = each.value.principal
  permission = each.value.permission
}

resource "databricks_secret" "this" {
  for_each = local.secret_entries

  scope                   = databricks_secret_scope.this[each.value.scope_key].name
  key                     = each.value.secret_key
  string_value_wo_version = each.value.version
  string_value_wo         = var.secret_values == null ? null : lookup(var.secret_values, each.key, null)
}
