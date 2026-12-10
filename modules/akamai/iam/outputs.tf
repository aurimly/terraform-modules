output "group_ids" {
  description = "IAM group IDs keyed like var.groups."
  value       = { for k, g in akamai_iam_group.group : k => g.id }
}

output "role_ids" {
  description = "IAM role IDs keyed like var.roles."
  value       = { for k, r in akamai_iam_role.role : k => r.id }
}

output "user_identity_ids" {
  description = "IAM user identity IDs keyed like var.users."
  value       = { for k, u in akamai_iam_user.user : k => u.id }
}

output "user_names" {
  description = "Computed IAM login names keyed like var.users."
  value       = { for k, u in akamai_iam_user.user : k => u.user_name }
}

output "api_client_ids" {
  description = "IAM API client IDs keyed like var.api_clients."
  value       = { for k, c in akamai_iam_api_client.api_client : k => c.client_id }
}

output "api_client_credentials" {
  description = "IAM API client credentials keyed like var.api_clients. Treat as secrets."
  sensitive   = true
  value = {
    for k, c in akamai_iam_api_client.api_client : k => {
      client_token  = c.credential.client_token
      client_secret = c.credential.client_secret
      access_token  = c.access_token
      base_url      = c.base_url
    }
  }
}

output "cidr_block_ids" {
  description = "IAM CIDR block IDs keyed like var.cidr_blocks."
  value       = { for k, c in akamai_iam_cidr_block.cidr_block : k => c.cidr_block_id }
}

output "ip_allowlist_enabled" {
  description = "Account IP allowlist switch, or null when unmanaged."
  value       = var.ip_allowlist == null ? null : akamai_iam_ip_allowlist.ip_allowlist[0].enable
}

output "blocked_user_property_ids" {
  description = "Blocked-user property set IDs keyed like var.blocked_user_properties."
  value       = { for k, b in akamai_iam_blocked_user_properties.blocked : k => b.id }
}
