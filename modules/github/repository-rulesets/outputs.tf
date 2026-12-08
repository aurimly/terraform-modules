output "repository_ruleset_ids" {
  description = "Map of repository ruleset key => numeric ruleset ID."
  value       = { for key, ruleset in github_repository_ruleset.repository_ruleset : key => ruleset.ruleset_id }
}

output "repository_ruleset_node_ids" {
  description = "Map of repository ruleset key => GraphQL node ID."
  value       = { for key, ruleset in github_repository_ruleset.repository_ruleset : key => ruleset.node_id }
}

output "repository_ruleset_names" {
  description = "Map of repository ruleset key => ruleset name."
  value       = { for key, ruleset in github_repository_ruleset.repository_ruleset : key => ruleset.name }
}

output "organization_ruleset_ids" {
  description = "Map of organization ruleset key => numeric ruleset ID."
  value       = { for key, ruleset in github_organization_ruleset.organization_ruleset : key => ruleset.ruleset_id }
}

output "organization_ruleset_node_ids" {
  description = "Map of organization ruleset key => GraphQL node ID."
  value       = { for key, ruleset in github_organization_ruleset.organization_ruleset : key => ruleset.node_id }
}

output "organization_ruleset_names" {
  description = "Map of organization ruleset key => ruleset name."
  value       = { for key, ruleset in github_organization_ruleset.organization_ruleset : key => ruleset.name }
}
