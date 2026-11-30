output "policy_ids" {
  description = "Policy IDs, keyed by key."
  value       = { for k, p in cloudflare_zero_trust_gateway_policy.policy : k => p.id }
}
