output "authentication_policy_fully_qualified_names" {
  description = "Map of authentication policy key => fully qualified name (quoted form). Use in attachments and grants."
  value       = { for k, p in snowflake_authentication_policy.authentication_policy : k => p.fully_qualified_name }
}

output "authentication_policy_names" {
  description = "Map of authentication policy key => policy name."
  value       = { for k, p in snowflake_authentication_policy.authentication_policy : k => p.name }
}

output "authentication_policy_ids" {
  description = "Map of authentication policy key => Terraform provider ID (used for imports)."
  value       = { for k, p in snowflake_authentication_policy.authentication_policy : k => p.id }
}

output "account_authentication_policy_attachment_ids" {
  description = "Map of account attachment key => Terraform provider ID."
  value       = { for k, a in snowflake_account_authentication_policy_attachment.account : k => a.id }
}

output "user_authentication_policy_attachment_ids" {
  description = "Map of user attachment key => Terraform provider ID."
  value       = { for k, a in snowflake_user_authentication_policy_attachment.user : k => a.id }
}
