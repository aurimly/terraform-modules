output "service_arns" {
  description = "Map of service key => service ARN."
  value = merge(
    { for k, s in aws_ecs_service.service : k => s.arn },
    { for k, s in aws_ecs_service.external : k => s.arn },
  )
}

output "service_names" {
  description = "Map of service key => service name."
  value = merge(
    { for k, s in aws_ecs_service.service : k => s.name },
    { for k, s in aws_ecs_service.external : k => s.name },
  )
}

output "task_definition_arns" {
  description = "Map of service key => task definition ARN (includes the :revision suffix — the value to log and inspect for rollbacks)."
  value       = { for k, t in aws_ecs_task_definition.task_definition : k => t.arn }
}
