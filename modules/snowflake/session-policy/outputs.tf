output "session_policy_fully_qualified_names" {
  description = "Map of session policy key => fully qualified name (quoted form). Use in attachments and grants."
  value       = { for k, p in snowflake_session_policy.session_policy : k => p.fully_qualified_name }
}

output "session_policy_names" {
  description = "Map of session policy key => policy name."
  value       = { for k, p in snowflake_session_policy.session_policy : k => p.name }
}

output "session_policy_ids" {
  description = "Map of session policy key => Terraform provider ID (used for imports)."
  value       = { for k, p in snowflake_session_policy.session_policy : k => p.id }
}

output "account_session_policy_attachment_ids" {
  description = "Map of account attachment key => Terraform provider ID."
  value       = { for k, a in snowflake_account_session_policy_attachment.account : k => a.id }
}

output "user_session_policy_attachment_ids" {
  description = "Map of user attachment key => Terraform provider ID."
  value       = { for k, a in snowflake_user_session_policy_attachment.user : k => a.id }
}
