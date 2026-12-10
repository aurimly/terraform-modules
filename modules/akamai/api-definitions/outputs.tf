output "api_ids" {
  description = "API IDs keyed like var.apis."
  value       = { for k, a in akamai_apidefinitions_api.api : k => a.id }
}

output "api_latest_versions" {
  description = "Latest API versions keyed like var.apis."
  value       = { for k, a in akamai_apidefinitions_api.api : k => a.latest_version }
}

output "api_staging_versions" {
  description = "API versions currently deployed in staging keyed like var.apis."
  value       = { for k, a in akamai_apidefinitions_api.api : k => a.staging_version }
}

output "api_production_versions" {
  description = "API versions currently deployed in production keyed like var.apis."
  value       = { for k, a in akamai_apidefinitions_api.api : k => a.production_version }
}

output "resource_operations_versions" {
  description = "API version updated by each resource-operation set, keyed like var.resource_operations."
  value       = { for k, r in akamai_apidefinitions_resource_operations.operations : k => r.version }
}

output "activation_statuses" {
  description = "Activation result status keyed like var.activations."
  value       = { for k, a in akamai_apidefinitions_activation.activation : k => a.status }
}
