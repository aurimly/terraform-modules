output "user_ids" {
  description = "Map of user key => Databricks account SCIM user ID."
  value       = { for key, user in databricks_user.this : key => user.id }
}

output "user_names" {
  description = "Map of user key => Databricks user_name (email)."
  value       = { for key, user in databricks_user.this : key => user.user_name }
}
