output "role_definition_ids" {
  description = "Map of input key => role definition GUID. This is the `roleDefinitionId` part of ARM IDs, not a full resource ID."
  value       = { for k, r in azurerm_role_definition.role_definition : k => r.role_definition_id }
}

output "role_definition_resource_ids" {
  description = "Map of input key => role definition ARM ID, the value to hand to role assignments (azure/subscription-iam `role_definition_id`)."
  value       = { for k, r in azurerm_role_definition.role_definition : k => r.role_definition_resource_id }
}
