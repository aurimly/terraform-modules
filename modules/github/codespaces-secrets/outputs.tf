output "repository_secret_names" {
  description = "Map of repository secret key => secret name."
  value       = { for key, secret in github_codespaces_secret.repository_secret : key => secret.secret_name }
}

output "organization_secret_names" {
  description = "Map of organization secret key => secret name."
  value       = { for key, secret in github_codespaces_organization_secret.organization_secret : key => secret.secret_name }
}

output "repository_secret_updated_ats" {
  description = "Map of repository secret key => last update timestamp reported by GitHub."
  value       = { for key, secret in github_codespaces_secret.repository_secret : key => secret.updated_at }
}

output "organization_secret_updated_ats" {
  description = "Map of organization secret key => last update timestamp reported by GitHub."
  value       = { for key, secret in github_codespaces_organization_secret.organization_secret : key => secret.updated_at }
}
