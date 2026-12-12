locals {
  groups = var.management_groups

  depth_1 = { for k, g in local.groups : k => g.parent_management_group_key == null }
  depth_2 = { for k, g in local.groups : k => g.parent_management_group_key != null && try(local.depth_1[g.parent_management_group_key], false) }
  depth_3 = { for k, g in local.groups : k => g.parent_management_group_key != null && try(local.depth_2[g.parent_management_group_key], false) }
  depth_4 = { for k, g in local.groups : k => g.parent_management_group_key != null && try(local.depth_3[g.parent_management_group_key], false) }
  depth_5 = { for k, g in local.groups : k => g.parent_management_group_key != null && try(local.depth_4[g.parent_management_group_key], false) }
  depth_6 = { for k, g in local.groups : k => g.parent_management_group_key != null && try(local.depth_5[g.parent_management_group_key], false) }

  group_depth = {
    for k, g in local.groups : k =>
    local.depth_1[k] ? 1 : local.depth_2[k] ? 2 : local.depth_3[k] ? 3 : local.depth_4[k] ? 4 : local.depth_5[k] ? 5 : local.depth_6[k] ? 6 : 0
  }

  group_ids = merge([
    for level in [
      azurerm_management_group.level_1,
      azurerm_management_group.level_2,
      azurerm_management_group.level_3,
      azurerm_management_group.level_4,
      azurerm_management_group.level_5,
      azurerm_management_group.level_6,
      ] : {
      for k, g in level : k => g.id
    }
  ]...)

  group_names = merge([
    for level in [
      azurerm_management_group.level_1,
      azurerm_management_group.level_2,
      azurerm_management_group.level_3,
      azurerm_management_group.level_4,
      azurerm_management_group.level_5,
      azurerm_management_group.level_6,
      ] : {
      for k, g in level : k => g.name
    }
  ]...)

  tenant_scoped_ids = merge([
    for level in [
      azurerm_management_group.level_1,
      azurerm_management_group.level_2,
      azurerm_management_group.level_3,
      azurerm_management_group.level_4,
      azurerm_management_group.level_5,
      azurerm_management_group.level_6,
      ] : {
      for k, g in level : k => g.tenant_scoped_id
    }
  ]...)
}

resource "azurerm_management_group" "level_1" {
  for_each = { for k, g in local.groups : k => g if local.group_depth[k] == 1 }

  name                       = each.value.name
  display_name               = each.value.display_name
  parent_management_group_id = each.value.parent_management_group_id
}

resource "azurerm_management_group" "level_2" {
  for_each = { for k, g in local.groups : k => g if local.group_depth[k] == 2 }

  name                       = each.value.name
  display_name               = each.value.display_name
  parent_management_group_id = azurerm_management_group.level_1[each.value.parent_management_group_key].id
}

resource "azurerm_management_group" "level_3" {
  for_each = { for k, g in local.groups : k => g if local.group_depth[k] == 3 }

  name                       = each.value.name
  display_name               = each.value.display_name
  parent_management_group_id = azurerm_management_group.level_2[each.value.parent_management_group_key].id
}

resource "azurerm_management_group" "level_4" {
  for_each = { for k, g in local.groups : k => g if local.group_depth[k] == 4 }

  name                       = each.value.name
  display_name               = each.value.display_name
  parent_management_group_id = azurerm_management_group.level_3[each.value.parent_management_group_key].id
}

resource "azurerm_management_group" "level_5" {
  for_each = { for k, g in local.groups : k => g if local.group_depth[k] == 5 }

  name                       = each.value.name
  display_name               = each.value.display_name
  parent_management_group_id = azurerm_management_group.level_4[each.value.parent_management_group_key].id
}

resource "azurerm_management_group" "level_6" {
  for_each = { for k, g in local.groups : k => g if local.group_depth[k] == 6 }

  name                       = each.value.name
  display_name               = each.value.display_name
  parent_management_group_id = azurerm_management_group.level_5[each.value.parent_management_group_key].id
}

resource "azurerm_management_group_subscription_association" "association" {
  for_each = var.subscription_associations

  management_group_id = each.value.management_group_key != null ? lookup(local.group_ids, each.value.management_group_key, null) : each.value.management_group_id
  subscription_id     = "/subscriptions/${each.value.subscription_id}"

  lifecycle {
    precondition {
      condition     = each.value.management_group_key == null || contains(keys(var.management_groups), each.value.management_group_key)
      error_message = "association \"${each.key}\": management_group_key \"${coalesce(each.value.management_group_key, "-")}\" is not a key of management_groups."
    }
  }
}
