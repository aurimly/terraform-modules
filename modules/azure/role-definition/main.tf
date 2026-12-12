resource "azurerm_role_definition" "role_definition" {
  for_each = var.role_definitions

  name               = each.value.name
  scope              = each.value.scope
  description        = each.value.description
  role_definition_id = each.value.role_definition_id
  assignable_scopes  = each.value.assignable_scopes

  dynamic "permissions" {
    for_each = each.value.permissions
    content {
      actions          = permissions.value.actions
      not_actions      = permissions.value.not_actions
      data_actions     = permissions.value.data_actions
      not_data_actions = permissions.value.not_data_actions
    }
  }
}
