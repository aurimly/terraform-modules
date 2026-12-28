output "service_principal_ids" {
  description = "Map of service principal key => Databricks account SCIM service principal ID."
  value       = { for key, sp in databricks_service_principal.this : key => sp.id }
}

output "application_ids" {
  description = "Map of service principal key => Databricks application ID (UUID)."
  value       = { for key, sp in databricks_service_principal.this : key => sp.application_id }
}
