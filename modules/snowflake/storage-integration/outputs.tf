output "storage_integration_fully_qualified_names" {
  description = "Map of integration key => fully qualified name (quoted form). Use in stages and grants."
  value = merge(
    { for k, r in snowflake_storage_integration_aws.aws : k => r.fully_qualified_name },
    { for k, r in snowflake_storage_integration_azure.azure : k => r.fully_qualified_name },
    { for k, r in snowflake_storage_integration_gcs.gcs : k => r.fully_qualified_name },
  )
}

output "storage_integration_names" {
  description = "Map of integration key => plain integration name. Pass to snowflake/stage's storage_integration attribute (pipes take a notification integration, not a storage integration)."
  value = merge(
    { for k, r in snowflake_storage_integration_aws.aws : k => r.name },
    { for k, r in snowflake_storage_integration_azure.azure : k => r.name },
    { for k, r in snowflake_storage_integration_gcs.gcs : k => r.name },
  )
}

output "storage_integration_ids" {
  description = "Map of integration key => Terraform provider ID (quoted name, used for imports)."
  value = merge(
    { for k, r in snowflake_storage_integration_aws.aws : k => r.id },
    { for k, r in snowflake_storage_integration_azure.azure : k => r.id },
    { for k, r in snowflake_storage_integration_gcs.gcs : k => r.id },
  )
}

output "storage_integration_aws_iam" {
  description = "Map of AWS integration key => the IAM user ARN and external ID Snowflake generated (`DESCRIBE STORAGE INTEGRATION`). Put both into the IAM role trust policy; read after apply."
  value = {
    for k, r in snowflake_storage_integration_aws.aws : k => {
      iam_user_arn = try(r.describe_output[0].iam_user_arn, null)
      external_id  = try(r.describe_output[0].external_id, null)
    }
  }
}

output "storage_integration_azure_consent" {
  description = "Map of Azure integration key => the consent URL and multi-tenant application name Snowflake generated. Complete the consent flow, then assign that application a data-plane role (e.g. Storage Blob Data Reader) on the storage account/container — consent alone does not grant blob access; read after apply."
  value = {
    for k, r in snowflake_storage_integration_azure.azure : k => {
      consent_url           = try(r.describe_output[0].consent_url, null)
      multi_tenant_app_name = try(r.describe_output[0].multi_tenant_app_name, null)
    }
  }
}

output "storage_integration_gcs_service_accounts" {
  description = "Map of GCS integration key => the Snowflake service account to grant object access on the bucket; read after apply."
  value = {
    for k, r in snowflake_storage_integration_gcs.gcs : k => try(r.describe_output[0].service_account, null)
  }
}
