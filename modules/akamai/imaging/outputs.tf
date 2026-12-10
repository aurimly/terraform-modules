output "policy_set_ids" {
  description = "Policy set IDs keyed like var.policy_sets."
  value       = { for k, s in akamai_imaging_policy_set.policy_set : k => s.id }
}

output "policy_set_names" {
  description = "Policy set names keyed like var.policy_sets."
  value       = { for k, s in var.policy_sets : k => s.name }
}

output "policy_set_types" {
  description = "Policy set types (IMAGE or VIDEO) keyed like var.policy_sets."
  value       = { for k, s in var.policy_sets : k => s.type }
}

output "policy_ids" {
  description = "Policy resource IDs keyed like var.policies. The provider ID is `<policy_set_id>:<policy_id>`."
  value = merge(
    { for k, p in akamai_imaging_policy_image.policy : k => p.id },
    { for k, p in akamai_imaging_policy_video.policy : k => p.id }
  )
}

output "policy_versions" {
  description = "Current policy versions keyed like var.policies."
  value = merge(
    { for k, p in akamai_imaging_policy_image.policy : k => p.version },
    { for k, p in akamai_imaging_policy_video.policy : k => p.version }
  )
}
