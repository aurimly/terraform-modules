terraform {
  required_providers {
    databricks = {
      source  = "databricks/databricks"
      version = ">= 1.88.0"
    }
  }
}

locals {
  storage_credentials = {
    for key, credential in var.storage_credentials : key => merge(credential, {
      provider       = upper(credential.provider)
      isolation_mode = credential.isolation_mode != null ? upper(credential.isolation_mode) : null
    })
  }
}

resource "databricks_storage_credential" "this" {
  for_each = local.storage_credentials

  name            = each.value.name
  comment         = each.value.comment
  owner           = each.value.owner
  read_only       = each.value.read_only
  skip_validation = each.value.skip_validation
  force_destroy   = each.value.force_destroy
  force_update    = each.value.force_update
  isolation_mode  = each.value.isolation_mode
  metastore_id    = each.value.metastore_id

  dynamic "aws_iam_role" {
    for_each = each.value.provider == "AWS" ? [each.value.aws_iam_role_arn] : []

    content {
      role_arn = aws_iam_role.value
    }
  }

  dynamic "azure_managed_identity" {
    for_each = each.value.provider == "AZURE" ? [each.value] : []

    content {
      access_connector_id = azure_managed_identity.value.azure_access_connector_id
      managed_identity_id = azure_managed_identity.value.azure_managed_identity_id
    }
  }

  dynamic "databricks_gcp_service_account" {
    for_each = each.value.provider == "GCP" ? [1] : []

    content {}
  }
}
