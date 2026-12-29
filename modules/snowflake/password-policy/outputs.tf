output "password_policy_fully_qualified_names" {
  description = "Map of password policy key => fully qualified name (quoted form). Use in attachments and grants."
  value       = { for k, p in snowflake_password_policy.password_policy : k => p.fully_qualified_name }
}

output "password_policy_names" {
  description = "Map of password policy key => policy name."
  value       = { for k, p in snowflake_password_policy.password_policy : k => p.name }
}

output "password_policy_ids" {
  description = "Map of password policy key => Terraform provider ID (used for imports)."
  value       = { for k, p in snowflake_password_policy.password_policy : k => p.id }
}

output "account_password_policy_attachment_ids" {
  description = "Map of account attachment key => Terraform provider ID (legacy DB|SCHEMA|POLICY form)."
  value       = { for k, a in snowflake_account_password_policy_attachment.account : k => a.id }
}

output "user_password_policy_attachment_ids" {
  description = "Map of user attachment key => Terraform provider ID (\"USER\"|\"db\".\"schema\".\"policy\")."
  value       = { for k, a in snowflake_user_password_policy_attachment.user : k => a.id }
}
