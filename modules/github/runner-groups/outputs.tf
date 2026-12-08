output "runner_group_ids" {
  description = "Map of runner group key => runner group ID."
  value       = { for key, group in github_actions_runner_group.group : key => group.id }
}

output "runner_group_names" {
  description = "Map of runner group key => runner group name."
  value       = { for key, group in github_actions_runner_group.group : key => group.name }
}

output "hosted_runner_ids" {
  description = "Map of hosted runner key => hosted runner ID."
  value       = { for key, runner in github_actions_hosted_runner.runner : key => runner.id }
}

output "hosted_runner_names" {
  description = "Map of hosted runner key => hosted runner name."
  value       = { for key, runner in github_actions_hosted_runner.runner : key => runner.name }
}

output "hosted_runner_runner_group_ids" {
  description = "Map of hosted runner key => numeric runner group ID."
  value       = { for key, runner in github_actions_hosted_runner.runner : key => runner.runner_group_id }
}
