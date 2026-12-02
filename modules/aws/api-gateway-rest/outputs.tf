output "api_ids" {
  description = "Map of api key => REST API id."
  value       = { for k, a in aws_api_gateway_rest_api.api : k => a.id }
}

output "api_arns" {
  description = "Map of api key => REST API ARN."
  value       = { for k, a in aws_api_gateway_rest_api.api : k => a.arn }
}

output "api_execution_arns" {
  description = "Map of api key => execution ARN (used as e.g. a Lambda permission source ARN)."
  value       = { for k, a in aws_api_gateway_rest_api.api : k => a.execution_arn }
}

output "api_root_resource_ids" {
  description = "Map of api key => id of the API's implicit root resource (/) — the parent for root-level methods and the entry point for building paths consumer-side."
  value       = { for k, a in aws_api_gateway_rest_api.api : k => a.root_resource_id }
}

output "stage_ids" {
  description = "Map of api key => stage id (one stage per api with a stage object)."
  value       = { for k, s in aws_api_gateway_stage.stage : k => s.id }
}

output "stage_invoke_urls" {
  description = "Map of api key => stage invoke URL."
  value       = { for k, s in aws_api_gateway_stage.stage : k => s.invoke_url }
}

output "resource_ids" {
  description = "Map of \"api-key.resource-key\" => resource id."
  value       = { for k, r in aws_api_gateway_resource.resource : k => r.id }
}

output "method_ids" {
  description = "Map of \"api-key.method-key\" => method id."
  value       = { for k, m in aws_api_gateway_method.method : k => m.id }
}

output "integration_ids" {
  description = "Map of \"api-key.method-key\" => integration id."
  value       = { for k, i in aws_api_gateway_integration.integration : k => i.id }
}

output "model_ids" {
  description = "Map of \"api-key.model-key\" => model id."
  value       = { for k, m in aws_api_gateway_model.model : k => m.id }
}

output "validator_ids" {
  description = "Map of \"api-key.validator-key\" => request validator id."
  value       = { for k, v in aws_api_gateway_request_validator.validator : k => v.id }
}

output "authorizer_ids" {
  description = "Map of \"api-key.authorizer-key\" => authorizer id."
  value       = { for k, a in aws_api_gateway_authorizer.authorizer : k => a.id }
}

output "api_key_ids" {
  description = "Map of api key key => API key resource id."
  value       = { for k, k2 in aws_api_gateway_api_key.api_key : k => k2.id }
}

output "api_key_values" {
  description = "Map of api key key => API key string. Present only when `value` was omitted (API Gateway generates the key) — never print these; treat as secret."
  value       = { for k, k2 in aws_api_gateway_api_key.api_key : k => k2.value }
  sensitive   = true
}

output "usage_plan_ids" {
  description = "Map of usage plan key => usage plan id."
  value       = { for k, p in aws_api_gateway_usage_plan.usage_plan : k => p.id }
}

output "domain_regional_names" {
  description = "Map of domain key => regional domain name, for Route 53 alias records."
  value       = { for k, d in aws_api_gateway_domain_name.domain : k => d.regional_domain_name }
}

output "domain_regional_zone_ids" {
  description = "Map of domain key => regional hosted zone id (Route 53 alias zone id)."
  value       = { for k, d in aws_api_gateway_domain_name.domain : k => d.regional_hosted_zone_id }
}

output "base_path_mapping_ids" {
  description = "Map of mapping key => base path mapping id."
  value       = { for k, m in aws_api_gateway_base_path_mapping.base_path_mapping : k => m.id }
}
