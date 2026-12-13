output "scalable_target_arns" {
  description = "Map of scalable target key => target ARN."
  value       = { for k, t in aws_appautoscaling_target.target : k => t.arn }
}

output "scalable_target_ids" {
  description = "Map of scalable target key => provider ID (the namespace's resource_id; see the README import section for the composite import ID)."
  value       = { for k, t in aws_appautoscaling_target.target : k => t.id }
}

output "policy_arns" {
  description = "Map of \"target-key.policy-key\" => scaling policy ARN."
  value       = { for k, p in aws_appautoscaling_policy.policy : k => p.arn }
}

output "policy_alarm_arns" {
  description = "Map of \"target-key.policy-key\" => CloudWatch alarm ARNs created by the target tracking policy."
  value       = { for k, p in aws_appautoscaling_policy.policy : k => p.alarm_arns }
}

output "scheduled_action_arns" {
  description = "Map of \"target-key.action-key\" => scheduled action ARN."
  value       = { for k, s in aws_appautoscaling_scheduled_action.scheduled_action : k => s.arn }
}
