output "storage_credential_ids" {
  description = "Map of storage credential key => provider ID (the credential name)."
  value       = { for key, credential in databricks_storage_credential.this : key => credential.id }
}

output "storage_credential_unique_ids" {
  description = "Map of storage credential key => Databricks unique storage credential ID."
  value       = { for key, credential in databricks_storage_credential.this : key => credential.storage_credential_id }
}

output "aws_external_ids" {
  description = "Map of storage credential key => Databricks-generated AWS external ID for the role trust policy. AWS entries only."
  value = {
    for key, credential in local.storage_credentials : key => try(databricks_storage_credential.this[key].aws_iam_role[0].external_id, null)
    if credential.provider == "AWS"
  }
}

output "aws_unity_catalog_iam_arns" {
  description = "Map of storage credential key => Unity Catalog IAM ARN the AWS role must allow to assume it. AWS entries only."
  value = {
    for key, credential in local.storage_credentials : key => try(databricks_storage_credential.this[key].aws_iam_role[0].unity_catalog_iam_arn, null)
    if credential.provider == "AWS"
  }
}

output "azure_credential_ids" {
  description = "Map of storage credential key => Databricks credential ID for the Azure managed identity. AZURE entries only."
  value = {
    for key, credential in local.storage_credentials : key => try(databricks_storage_credential.this[key].azure_managed_identity[0].credential_id, null)
    if credential.provider == "AZURE"
  }
}

output "gcp_service_account_emails" {
  description = "Map of storage credential key => Databricks-managed GCP service account email. GCP entries only."
  value = {
    for key, credential in local.storage_credentials : key => try(databricks_storage_credential.this[key].databricks_gcp_service_account[0].email, null)
    if credential.provider == "GCP"
  }
}
