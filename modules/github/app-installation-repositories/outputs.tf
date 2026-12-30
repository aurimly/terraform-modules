output "installation_ids" {
  description = "Map of installation key => GitHub App installation ID."
  value       = { for key, installation in github_app_installation_repositories.installation : key => installation.installation_id }
}

output "selected_repositories" {
  description = "Map of installation key => sorted list of selected repository names."
  value       = { for key, installation in github_app_installation_repositories.installation : key => sort(tolist(installation.selected_repositories)) }
}

output "ids" {
  description = "Map of installation key => resource ID (the installation ID)."
  value       = { for key, installation in github_app_installation_repositories.installation : key => installation.id }
}
