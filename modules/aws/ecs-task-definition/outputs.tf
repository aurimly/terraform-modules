output "task_definition_arns" {
  description = "Map of task definition key => full revision ARN (includes the :revision suffix)."
  value       = { for k, t in aws_ecs_task_definition.task_definition : k => t.arn }
}

output "task_definition_arns_without_revision" {
  description = "Map of task definition key => ARN without the revision suffix."
  value       = { for k, t in aws_ecs_task_definition.task_definition : k => t.arn_without_revision }
}

output "task_definition_revisions" {
  description = "Map of task definition key => revision number."
  value       = { for k, t in aws_ecs_task_definition.task_definition : k => t.revision }
}

output "task_definition_families" {
  description = "Map of task definition key => family name."
  value       = { for k, t in aws_ecs_task_definition.task_definition : k => t.family }
}
