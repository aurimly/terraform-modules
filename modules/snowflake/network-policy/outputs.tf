output "network_policy_fully_qualified_names" {
  description = "Map of network policy key => fully qualified name (quoted form). Use in grants and object tag associations."
  value       = { for k, p in snowflake_network_policy.network_policy : k => p.fully_qualified_name }
}

output "network_policy_names" {
  description = "Map of network policy key => stored (case-sensitive) policy name. Use for references that accept a bare name."
  value       = { for k, p in snowflake_network_policy.network_policy : k => p.name }
}

output "network_policy_ids" {
  description = "Map of network policy key => Terraform provider ID (bare name for created policies; an imported policy keeps the quoted FQN used at import until it is renamed)."
  value       = { for k, p in snowflake_network_policy.network_policy : k => p.id }
}
