output "capacity_provider_arns" {
  description = "Map of capacity provider key => ARN."
  value       = { for k, p in aws_ecs_capacity_provider.capacity_provider : k => p.arn }
}

output "capacity_provider_names" {
  description = "Map of capacity provider key => name (feed aws/ecs-cluster capacity_providers)."
  value       = { for k, p in aws_ecs_capacity_provider.capacity_provider : k => p.name }
}
