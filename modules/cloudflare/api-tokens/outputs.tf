output "token_ids" {
  description = "Token IDs, keyed by key."
  value       = { for k, t in cloudflare_api_token.token : k => t.id }
}

output "token_values" {
  description = "Token values, keyed by key. Returned once at creation; Terraform state holds the value from then on. Treat as write-once — rotate by replacing the token — and route the value into a secret manager rather than reading it out ad hoc."
  value       = { for k, t in cloudflare_api_token.token : k => t.value }
  sensitive   = true
}
