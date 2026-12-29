output "masking_policy_fully_qualified_names" {
  description = "Map of masking policy key => fully qualified name (quoted form). Use in table column masking_policy fields, tag masking_policies, and grants."
  value       = { for k, p in snowflake_masking_policy.masking_policy : k => p.fully_qualified_name }
}

output "masking_policy_ids" {
  description = "Map of masking policy key => Terraform provider ID (used for imports)."
  value       = { for k, p in snowflake_masking_policy.masking_policy : k => p.id }
}
