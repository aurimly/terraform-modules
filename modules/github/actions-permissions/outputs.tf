output "organization_permissions_id" {
  description = "Organization Actions permissions ID, or null when the organization permissions object is not set."
  value       = one([for resource in github_actions_organization_permissions.organization : resource.id])
}

output "organization_workflow_permissions_id" {
  description = "Organization workflow permissions ID, or null when workflow_permissions is not set."
  value       = one([for resource in github_actions_organization_workflow_permissions.organization : resource.id])
}

output "repository_permissions_ids" {
  description = "Map of repository key => repository permissions ID."
  value       = { for key, resource in github_actions_repository_permissions.repository : key => resource.id }
}

output "repository_workflow_permissions_ids" {
  description = "Map of repository key => repository workflow permissions ID."
  value       = { for key, resource in github_workflow_repository_permissions.repository : key => resource.id }
}

output "repository_access_level_ids" {
  description = "Map of repository key => repository access level ID."
  value       = { for key, resource in github_actions_repository_access_level.repository : key => resource.id }
}
