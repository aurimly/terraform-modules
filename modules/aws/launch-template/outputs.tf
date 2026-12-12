output "launch_template_ids" {
  description = "Map of launch template key => launch template ID (lt-...)."
  value       = { for k, t in aws_launch_template.launch_template : k => t.id }
}

output "launch_template_arns" {
  description = "Map of launch template key => launch template ARN."
  value       = { for k, t in aws_launch_template.launch_template : k => t.arn }
}

output "launch_template_names" {
  description = "Map of launch template key => launch template name (auto-generated when name_prefix is used)."
  value       = { for k, t in aws_launch_template.launch_template : k => t.name }
}

output "launch_template_latest_versions" {
  description = "Map of launch template key => latest version number."
  value       = { for k, t in aws_launch_template.launch_template : k => t.latest_version }
}

output "launch_template_default_versions" {
  description = "Map of launch template key => current default version number."
  value       = { for k, t in aws_launch_template.launch_template : k => t.default_version }
}
