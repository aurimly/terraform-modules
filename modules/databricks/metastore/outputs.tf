output "metastore_ids" {
  description = "Map of metastore key => provider ID (same as metastore_id)."
  value       = { for key, metastore in databricks_metastore.this : key => metastore.id }
}

output "metastore_global_ids" {
  description = "Map of metastore key => global metastore ID (`<cloud>:<region>:<metastore_id>`)."
  value       = { for key, metastore in databricks_metastore.this : key => metastore.global_metastore_id }
}

output "assignment_ids" {
  description = "Map of assignment key => provider ID (`<workspace_id>|<metastore_id>`)."
  value       = { for key, assignment in databricks_metastore_assignment.this : key => assignment.id }
}

output "data_access_ids" {
  description = "Map of metastore key => default storage credential provider ID (`<metastore_id>|<name>`). Only metastores with data_access set are present."
  value       = { for key, data_access in databricks_metastore_data_access.this : key => data_access.id }
}

output "data_access_aws_external_ids" {
  description = "Map of metastore key => Databricks-generated AWS external ID for the role trust policy. Only AWS data_access entries are present."
  value = {
    for key, data_access in local.data_access : key => try(databricks_metastore_data_access.this[key].aws_iam_role[0].external_id, null)
    if upper(data_access.provider) == "AWS"
  }
}

output "data_access_aws_unity_catalog_iam_arns" {
  description = "Map of metastore key => Unity Catalog IAM ARN the AWS role must allow to assume it. Only AWS data_access entries are present."
  value = {
    for key, data_access in local.data_access : key => try(databricks_metastore_data_access.this[key].aws_iam_role[0].unity_catalog_iam_arn, null)
    if upper(data_access.provider) == "AWS"
  }
}

output "data_access_azure_credential_ids" {
  description = "Map of metastore key => Azure managed identity credential ID. Only AZURE data_access entries are present."
  value = {
    for key, data_access in local.data_access : key => try(databricks_metastore_data_access.this[key].azure_managed_identity[0].credential_id, null)
    if upper(data_access.provider) == "AZURE"
  }
}

output "data_access_gcp_service_account_emails" {
  description = "Map of metastore key => Databricks-managed GCP service account email. Only GCP data_access entries are present."
  value = {
    for key, data_access in local.data_access : key => try(databricks_metastore_data_access.this[key].databricks_gcp_service_account[0].email, null)
    if upper(data_access.provider) == "GCP"
  }
}
