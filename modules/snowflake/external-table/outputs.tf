output "external_table_fully_qualified_names" {
  description = "Map of external table key => fully qualified name (quoted form). Use in SELECTs, grants and streams."
  value       = { for k, t in snowflake_external_table.external_table : k => t.fully_qualified_name }
}

output "external_table_ids" {
  description = "Map of external table key => Terraform provider ID (pipe-separated database|schema|name, used for imports)."
  value       = { for k, t in snowflake_external_table.external_table : k => t.id }
}

output "external_table_owners" {
  description = "Map of external table key => owning role name as reported by Snowflake."
  value       = { for k, t in snowflake_external_table.external_table : k => t.owner }
}
