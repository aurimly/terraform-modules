output "autoscaling_group_arns" {
  description = "Map of Auto Scaling group key => group ARN."
  value       = { for k, g in aws_autoscaling_group.group : k => g.arn }
}

output "autoscaling_group_names" {
  description = "Map of Auto Scaling group key => group name (auto-generated when name_prefix is used)."
  value       = { for k, g in aws_autoscaling_group.group : k => g.name }
}

output "autoscaling_policy_arns" {
  description = "Map of \"group-key.policy-key\" => scaling policy ARN."
  value       = { for k, p in aws_autoscaling_policy.policy : k => p.arn }
}

output "autoscaling_schedule_arns" {
  description = "Map of \"group-key.schedule-key\" => scheduled action ARN."
  value       = { for k, s in aws_autoscaling_schedule.schedule : k => s.arn }
}

output "autoscaling_lifecycle_hook_names" {
  description = "Map of \"group-key.hook-key\" => lifecycle hook name."
  value       = { for k, h in aws_autoscaling_lifecycle_hook.lifecycle_hook : k => h.name }
}
