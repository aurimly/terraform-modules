terraform {
  required_providers {
    databricks = {
      source  = "databricks/databricks"
      version = ">= 1.116.0"
    }
  }
}

locals {
  metastores = {
    for k, m in var.metastores : k => merge(m, {
      delta_sharing_scope = m.delta_sharing_scope != null ? upper(m.delta_sharing_scope) : null
    })
  }

  data_access = {
    for k, m in var.metastores : k => m.data_access
    if m.data_access != null
  }
}

resource "databricks_metastore" "this" {
  for_each = local.metastores

  name                                              = each.value.name
  region                                            = each.value.region
  storage_root                                      = each.value.storage_root
  owner                                             = each.value.owner
  external_access_enabled                           = each.value.external_access_enabled
  delta_sharing_scope                               = each.value.delta_sharing_scope
  delta_sharing_recipient_token_lifetime_in_seconds = each.value.delta_sharing_recipient_token_lifetime_in_seconds
  delta_sharing_organization_name                   = each.value.delta_sharing_organization_name
  force_destroy                                     = each.value.force_destroy
}

resource "databricks_metastore_assignment" "this" {
  for_each = var.assignments

  metastore_id = databricks_metastore.this[each.value.metastore_key].id
  workspace_id = each.value.workspace_id
}

resource "databricks_metastore_data_access" "this" {
  for_each = local.data_access

  metastore_id  = databricks_metastore.this[each.key].id
  name          = each.value.name
  is_default    = each.value.is_default
  read_only     = each.value.read_only
  force_destroy = each.value.force_destroy

  dynamic "aws_iam_role" {
    for_each = upper(each.value.provider) == "AWS" ? [each.value.aws_iam_role_arn] : []

    content {
      role_arn = aws_iam_role.value
    }
  }

  dynamic "azure_managed_identity" {
    for_each = upper(each.value.provider) == "AZURE" ? [each.value] : []

    content {
      access_connector_id = azure_managed_identity.value.azure_access_connector_id
      managed_identity_id = azure_managed_identity.value.azure_managed_identity_id
    }
  }

  dynamic "databricks_gcp_service_account" {
    for_each = upper(each.value.provider) == "GCP" ? [1] : []

    content {}
  }
}
