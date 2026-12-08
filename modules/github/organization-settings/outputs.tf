output "id" {
  description = "Numeric GitHub organization ID."
  value       = github_organization_settings.settings.id
}

output "billing_email" {
  description = "Billing email configured on the organization."
  value       = github_organization_settings.settings.billing_email
}
