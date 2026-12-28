output "group_ids" {
  description = "Map of group key => Databricks account SCIM group ID."
  value       = { for key, group in databricks_group.this : key => group.id }
}

output "group_names" {
  description = "Map of group key => Databricks group display name."
  value       = { for key, group in databricks_group.this : key => group.display_name }
}
