output "policy_ids" {
  description = "Cloudlets policy IDs, keyed by key."
  value       = { for k, p in akamai_cloudlets_policy.policy : k => p.id }
}

output "policy_versions" {
  description = "Latest policy version per key — the version a configured activation points at."
  value       = { for k, p in akamai_cloudlets_policy.policy : k => p.version }
}

output "activation_statuses" {
  description = "Activation status (per network) for entries with an activation, keyed by key."
  value       = { for k, a in akamai_cloudlets_policy_activation.activation : k => a.status }
}
