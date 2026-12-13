terraform {
  required_providers {
    snowflake = {
      source  = "snowflakedb/snowflake"
      version = ">= 2.18.0"
    }
  }
}

locals {
  aws_integrations = {
    for k, i in var.integrations : k => i
    if contains(["S3", "S3GOV", "S3CHINA"], upper(i.provider))
  }
  azure_integrations = { for k, i in var.integrations : k => i if upper(i.provider) == "AZURE" }
  gcs_integrations   = { for k, i in var.integrations : k => i if upper(i.provider) == "GCS" }
}

resource "snowflake_storage_integration_aws" "aws" {
  for_each = local.aws_integrations

  name                      = each.value.name
  enabled                   = each.value.enabled
  storage_provider          = upper(each.value.provider)
  storage_allowed_locations = toset(each.value.storage_allowed_locations)
  storage_blocked_locations = each.value.storage_blocked_locations != null ? toset(each.value.storage_blocked_locations) : null
  storage_aws_role_arn      = each.value.storage_aws_role_arn
  storage_aws_external_id   = each.value.storage_aws_external_id
  storage_aws_object_acl    = each.value.storage_aws_object_acl
  use_privatelink_endpoint  = each.value.use_privatelink_endpoint != null ? tostring(each.value.use_privatelink_endpoint) : null
  comment                   = each.value.comment
}

resource "snowflake_storage_integration_azure" "azure" {
  for_each = local.azure_integrations

  name                      = each.value.name
  enabled                   = each.value.enabled
  storage_allowed_locations = toset(each.value.storage_allowed_locations)
  storage_blocked_locations = each.value.storage_blocked_locations != null ? toset(each.value.storage_blocked_locations) : null
  azure_tenant_id           = each.value.azure_tenant_id
  use_privatelink_endpoint  = each.value.use_privatelink_endpoint != null ? tostring(each.value.use_privatelink_endpoint) : null
  comment                   = each.value.comment
}

resource "snowflake_storage_integration_gcs" "gcs" {
  for_each = local.gcs_integrations

  name                      = each.value.name
  enabled                   = each.value.enabled
  storage_allowed_locations = toset(each.value.storage_allowed_locations)
  storage_blocked_locations = each.value.storage_blocked_locations != null ? toset(each.value.storage_blocked_locations) : null
  comment                   = each.value.comment
}
