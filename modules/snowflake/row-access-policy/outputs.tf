output "row_access_policy_fully_qualified_names" {
  description = "Map of row access policy key => fully qualified name (quoted form). Use in table or view row access policy references and grants."
  value       = { for k, p in snowflake_row_access_policy.row_access_policy : k => p.fully_qualified_name }
}

output "row_access_policy_ids" {
  description = "Map of row access policy key => Terraform provider ID (used for imports)."
  value       = { for k, p in snowflake_row_access_policy.row_access_policy : k => p.id }
}
