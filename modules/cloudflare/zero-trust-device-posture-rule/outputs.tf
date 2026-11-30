output "rule_ids" {
  description = "Posture rule IDs, keyed by key. Reference in Gateway `device_posture` expressions (`device.posture.checks.reference in {<UUID>}`)."
  value       = { for k, r in cloudflare_zero_trust_device_posture_rule.rule : k => r.id }
}
