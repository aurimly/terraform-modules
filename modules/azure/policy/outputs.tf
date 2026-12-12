output "policy_definition_ids" {
  description = "Map of input key => policy definition resource ID. Hand these to azure/policy consumers as policy_definition_id, or to role assignments for remediation."
  value       = local.definition_ids
}

output "policy_definition_role_definition_ids" {
  description = "Map of input key => list of role definition IDs extracted from the definition's policy_rule (the roles a DeployIfNotExists/Modify assignment's identity needs)."
  value       = { for k, d in azurerm_policy_definition.definition : k => d.role_definition_ids }
}

output "policy_set_definition_ids" {
  description = "Map of input key => policy set definition resource ID (subscription or management group scoped, depending on management_group_id)."
  value       = local.set_definition_ids
}

output "policy_assignment_ids" {
  description = "Map of input key => policy assignment resource ID."
  value       = local.assignment_ids
}

output "policy_assignment_principal_ids" {
  description = "Map of input key => principal ID of the assignment's system-assigned or user-assigned identity, for entries with an identity. Grant this principal the roles it needs (policy_definition_role_definition_ids) with azure/subscription-iam or a management-group-scope assignment module."
  value = merge(
    { for k, a in azurerm_management_group_policy_assignment.mg_assignment : k => a.identity[0].principal_id if length(a.identity) > 0 },
    { for k, a in azurerm_subscription_policy_assignment.sub_assignment : k => a.identity[0].principal_id if length(a.identity) > 0 },
    { for k, a in azurerm_resource_group_policy_assignment.rg_assignment : k => a.identity[0].principal_id if length(a.identity) > 0 },
  )
}

output "policy_exemption_ids" {
  description = "Map of input key => policy exemption resource ID."
  value = merge(
    { for k, e in azurerm_management_group_policy_exemption.mg_exemption : k => e.id },
    { for k, e in azurerm_subscription_policy_exemption.sub_exemption : k => e.id },
    { for k, e in azurerm_resource_group_policy_exemption.rg_exemption : k => e.id },
  )
}
