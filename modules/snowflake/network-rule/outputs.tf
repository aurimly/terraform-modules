output "network_rule_fully_qualified_names" {
  description = "Map of network rule key => fully qualified name (quoted form). Use in network policy allowed/blocked network rule lists."
  value       = { for k, r in snowflake_network_rule.network_rule : k => r.fully_qualified_name }
}

output "network_rule_ids" {
  description = "Map of network rule key => Terraform provider ID (used for imports and references)."
  value       = { for k, r in snowflake_network_rule.network_rule : k => r.id }
}
