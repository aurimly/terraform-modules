locals {
  set_definitions_subscription     = { for k, s in var.policy_set_definitions : k => s if s.management_group_id == null }
  set_definitions_management_group = { for k, s in var.policy_set_definitions : k => s if s.management_group_id != null }

  management_group_assignments = { for k, a in var.policy_assignments : k => a if a.scope_type == "management_group" }
  subscription_assignments     = { for k, a in var.policy_assignments : k => a if a.scope_type == "subscription" }
  resource_group_assignments   = { for k, a in var.policy_assignments : k => a if a.scope_type == "resource_group" }

  management_group_exemptions = { for k, e in var.policy_exemptions : k => e if e.scope_type == "management_group" }
  subscription_exemptions     = { for k, e in var.policy_exemptions : k => e if e.scope_type == "subscription" }
  resource_group_exemptions   = { for k, e in var.policy_exemptions : k => e if e.scope_type == "resource_group" }

  definition_ids = { for k, d in azurerm_policy_definition.definition : k => d.id }

  set_definition_ids = merge(
    { for k, s in azurerm_policy_set_definition.set_definition : k => s.id },
    { for k, s in azurerm_management_group_policy_set_definition.set_definition : k => s.id },
  )

  assignment_ids = merge(
    { for k, a in azurerm_management_group_policy_assignment.mg_assignment : k => a.id },
    { for k, a in azurerm_subscription_policy_assignment.sub_assignment : k => a.id },
    { for k, a in azurerm_resource_group_policy_assignment.rg_assignment : k => a.id },
  )
}

resource "azurerm_policy_definition" "definition" {
  for_each = var.policy_definitions

  name                = each.value.name
  policy_type         = "Custom"
  mode                = each.value.mode
  display_name        = each.value.display_name
  description         = each.value.description
  management_group_id = each.value.management_group_id
  policy_rule         = each.value.policy_rule
  parameters          = each.value.parameters
  metadata            = each.value.metadata
}

resource "azurerm_policy_set_definition" "set_definition" {
  for_each = local.set_definitions_subscription

  name         = each.value.name
  policy_type  = "Custom"
  display_name = each.value.display_name
  description  = each.value.description
  parameters   = each.value.parameters
  metadata     = each.value.metadata

  dynamic "policy_definition_reference" {
    for_each = each.value.definition_references
    content {
      policy_definition_id = policy_definition_reference.value.policy_definition_id != null ? policy_definition_reference.value.policy_definition_id : lookup(local.definition_ids, policy_definition_reference.value.policy_definition_key, null)
      parameter_values     = policy_definition_reference.value.parameter_values
      reference_id         = policy_definition_reference.value.reference_id
      policy_group_names   = policy_definition_reference.value.policy_group_names
      version              = policy_definition_reference.value.version
    }
  }

  dynamic "policy_definition_group" {
    for_each = each.value.definition_groups
    content {
      name                            = policy_definition_group.value.name
      display_name                    = policy_definition_group.value.display_name
      category                        = policy_definition_group.value.category
      description                     = policy_definition_group.value.description
      additional_metadata_resource_id = policy_definition_group.value.additional_metadata_resource_id
    }
  }

  lifecycle {
    precondition {
      condition = alltrue([
        for rk, r in each.value.definition_references :
        r.policy_definition_key == null || contains(keys(var.policy_definitions), r.policy_definition_key)
      ])
      error_message = "policy set definition \"${each.key}\": a definition_references entry uses a policy_definition_key that is not a key of policy_definitions."
    }
  }
}

resource "azurerm_management_group_policy_set_definition" "set_definition" {
  for_each = local.set_definitions_management_group

  name                = each.value.name
  policy_type         = "Custom"
  display_name        = each.value.display_name
  description         = each.value.description
  management_group_id = each.value.management_group_id
  parameters          = each.value.parameters
  metadata            = each.value.metadata

  dynamic "policy_definition_reference" {
    for_each = each.value.definition_references
    content {
      policy_definition_id = policy_definition_reference.value.policy_definition_id != null ? policy_definition_reference.value.policy_definition_id : lookup(local.definition_ids, policy_definition_reference.value.policy_definition_key, null)
      parameter_values     = policy_definition_reference.value.parameter_values
      reference_id         = policy_definition_reference.value.reference_id
      policy_group_names   = policy_definition_reference.value.policy_group_names
      version              = policy_definition_reference.value.version
    }
  }

  dynamic "policy_definition_group" {
    for_each = each.value.definition_groups
    content {
      name                            = policy_definition_group.value.name
      display_name                    = policy_definition_group.value.display_name
      category                        = policy_definition_group.value.category
      description                     = policy_definition_group.value.description
      additional_metadata_resource_id = policy_definition_group.value.additional_metadata_resource_id
    }
  }

  lifecycle {
    precondition {
      condition = alltrue([
        for rk, r in each.value.definition_references :
        r.policy_definition_key == null || contains(keys(var.policy_definitions), r.policy_definition_key)
      ])
      error_message = "policy set definition \"${each.key}\": a definition_references entry uses a policy_definition_key that is not a key of policy_definitions."
    }
  }
}

resource "azurerm_management_group_policy_assignment" "mg_assignment" {
  for_each = local.management_group_assignments

  name                 = each.value.name
  management_group_id  = each.value.scope_id
  policy_definition_id = each.value.policy_definition_id != null ? each.value.policy_definition_id : each.value.policy_definition_key != null ? lookup(local.definition_ids, each.value.policy_definition_key, null) : lookup(local.set_definition_ids, each.value.policy_set_definition_key, null)
  display_name         = each.value.display_name
  description          = each.value.description
  enforce              = each.value.enforce
  location             = each.value.location
  parameters           = each.value.parameters
  metadata             = each.value.metadata
  not_scopes           = each.value.not_scopes

  dynamic "identity" {
    for_each = each.value.identity == null ? [] : [each.value.identity]
    content {
      type         = identity.value.type
      identity_ids = identity.value.identity_ids
    }
  }

  dynamic "non_compliance_message" {
    for_each = each.value.non_compliance_messages
    content {
      content                        = non_compliance_message.value.content
      policy_definition_reference_id = non_compliance_message.value.policy_definition_reference_id
    }
  }

  dynamic "overrides" {
    for_each = each.value.overrides
    content {
      value = overrides.value.value

      dynamic "selectors" {
        for_each = overrides.value.selectors
        content {
          kind   = selectors.value.kind
          in     = selectors.value.in
          not_in = selectors.value.not_in
        }
      }
    }
  }

  dynamic "resource_selectors" {
    for_each = each.value.resource_selectors
    content {
      name = resource_selectors.value.name

      dynamic "selectors" {
        for_each = resource_selectors.value.selectors
        content {
          kind   = selectors.value.kind
          in     = selectors.value.in
          not_in = selectors.value.not_in
        }
      }
    }
  }

  lifecycle {
    precondition {
      condition     = (each.value.policy_definition_key == null || contains(keys(var.policy_definitions), each.value.policy_definition_key)) && (each.value.policy_set_definition_key == null || contains(keys(var.policy_set_definitions), each.value.policy_set_definition_key))
      error_message = "policy assignment \"${each.key}\": policy_definition_key or policy_set_definition_key does not reference an entry of policy_definitions or policy_set_definitions."
    }
  }
}

resource "azurerm_subscription_policy_assignment" "sub_assignment" {
  for_each = local.subscription_assignments

  name                 = each.value.name
  subscription_id      = each.value.scope_id
  policy_definition_id = each.value.policy_definition_id != null ? each.value.policy_definition_id : each.value.policy_definition_key != null ? lookup(local.definition_ids, each.value.policy_definition_key, null) : lookup(local.set_definition_ids, each.value.policy_set_definition_key, null)
  display_name         = each.value.display_name
  description          = each.value.description
  enforce              = each.value.enforce
  location             = each.value.location
  parameters           = each.value.parameters
  metadata             = each.value.metadata
  not_scopes           = each.value.not_scopes

  dynamic "identity" {
    for_each = each.value.identity == null ? [] : [each.value.identity]
    content {
      type         = identity.value.type
      identity_ids = identity.value.identity_ids
    }
  }

  dynamic "non_compliance_message" {
    for_each = each.value.non_compliance_messages
    content {
      content                        = non_compliance_message.value.content
      policy_definition_reference_id = non_compliance_message.value.policy_definition_reference_id
    }
  }

  dynamic "overrides" {
    for_each = each.value.overrides
    content {
      value = overrides.value.value

      dynamic "selectors" {
        for_each = overrides.value.selectors
        content {
          kind   = selectors.value.kind
          in     = selectors.value.in
          not_in = selectors.value.not_in
        }
      }
    }
  }

  dynamic "resource_selectors" {
    for_each = each.value.resource_selectors
    content {
      name = resource_selectors.value.name

      dynamic "selectors" {
        for_each = resource_selectors.value.selectors
        content {
          kind   = selectors.value.kind
          in     = selectors.value.in
          not_in = selectors.value.not_in
        }
      }
    }
  }

  lifecycle {
    precondition {
      condition     = (each.value.policy_definition_key == null || contains(keys(var.policy_definitions), each.value.policy_definition_key)) && (each.value.policy_set_definition_key == null || contains(keys(var.policy_set_definitions), each.value.policy_set_definition_key))
      error_message = "policy assignment \"${each.key}\": policy_definition_key or policy_set_definition_key does not reference an entry of policy_definitions or policy_set_definitions."
    }
  }
}

resource "azurerm_resource_group_policy_assignment" "rg_assignment" {
  for_each = local.resource_group_assignments

  name                 = each.value.name
  resource_group_id    = each.value.scope_id
  policy_definition_id = each.value.policy_definition_id != null ? each.value.policy_definition_id : each.value.policy_definition_key != null ? lookup(local.definition_ids, each.value.policy_definition_key, null) : lookup(local.set_definition_ids, each.value.policy_set_definition_key, null)
  display_name         = each.value.display_name
  description          = each.value.description
  enforce              = each.value.enforce
  location             = each.value.location
  parameters           = each.value.parameters
  metadata             = each.value.metadata
  not_scopes           = each.value.not_scopes

  dynamic "identity" {
    for_each = each.value.identity == null ? [] : [each.value.identity]
    content {
      type         = identity.value.type
      identity_ids = identity.value.identity_ids
    }
  }

  dynamic "non_compliance_message" {
    for_each = each.value.non_compliance_messages
    content {
      content                        = non_compliance_message.value.content
      policy_definition_reference_id = non_compliance_message.value.policy_definition_reference_id
    }
  }

  dynamic "overrides" {
    for_each = each.value.overrides
    content {
      value = overrides.value.value

      dynamic "selectors" {
        for_each = overrides.value.selectors
        content {
          kind   = selectors.value.kind
          in     = selectors.value.in
          not_in = selectors.value.not_in
        }
      }
    }
  }

  dynamic "resource_selectors" {
    for_each = each.value.resource_selectors
    content {
      name = resource_selectors.value.name

      dynamic "selectors" {
        for_each = resource_selectors.value.selectors
        content {
          kind   = selectors.value.kind
          in     = selectors.value.in
          not_in = selectors.value.not_in
        }
      }
    }
  }

  lifecycle {
    precondition {
      condition     = (each.value.policy_definition_key == null || contains(keys(var.policy_definitions), each.value.policy_definition_key)) && (each.value.policy_set_definition_key == null || contains(keys(var.policy_set_definitions), each.value.policy_set_definition_key))
      error_message = "policy assignment \"${each.key}\": policy_definition_key or policy_set_definition_key does not reference an entry of policy_definitions or policy_set_definitions."
    }
  }
}

resource "azurerm_management_group_policy_exemption" "mg_exemption" {
  for_each = local.management_group_exemptions

  name                            = each.value.name
  management_group_id             = each.value.scope_id
  exemption_category              = each.value.exemption_category
  policy_assignment_id            = each.value.policy_assignment_id != null ? each.value.policy_assignment_id : lookup(local.assignment_ids, each.value.policy_assignment_key, null)
  display_name                    = each.value.display_name
  description                     = each.value.description
  expires_on                      = each.value.expires_on
  policy_definition_reference_ids = each.value.policy_definition_reference_ids
  metadata                        = each.value.metadata

  lifecycle {
    precondition {
      condition     = each.value.policy_assignment_key == null || contains(keys(var.policy_assignments), each.value.policy_assignment_key)
      error_message = "policy exemption \"${each.key}\": policy_assignment_key is not a key of policy_assignments."
    }
  }
}

resource "azurerm_subscription_policy_exemption" "sub_exemption" {
  for_each = local.subscription_exemptions

  name                            = each.value.name
  subscription_id                 = each.value.scope_id
  exemption_category              = each.value.exemption_category
  policy_assignment_id            = each.value.policy_assignment_id != null ? each.value.policy_assignment_id : lookup(local.assignment_ids, each.value.policy_assignment_key, null)
  display_name                    = each.value.display_name
  description                     = each.value.description
  expires_on                      = each.value.expires_on
  policy_definition_reference_ids = each.value.policy_definition_reference_ids
  metadata                        = each.value.metadata

  lifecycle {
    precondition {
      condition     = each.value.policy_assignment_key == null || contains(keys(var.policy_assignments), each.value.policy_assignment_key)
      error_message = "policy exemption \"${each.key}\": policy_assignment_key is not a key of policy_assignments."
    }
  }
}

resource "azurerm_resource_group_policy_exemption" "rg_exemption" {
  for_each = local.resource_group_exemptions

  name                            = each.value.name
  resource_group_id               = each.value.scope_id
  exemption_category              = each.value.exemption_category
  policy_assignment_id            = each.value.policy_assignment_id != null ? each.value.policy_assignment_id : lookup(local.assignment_ids, each.value.policy_assignment_key, null)
  display_name                    = each.value.display_name
  description                     = each.value.description
  expires_on                      = each.value.expires_on
  policy_definition_reference_ids = each.value.policy_definition_reference_ids
  metadata                        = each.value.metadata

  lifecycle {
    precondition {
      condition     = each.value.policy_assignment_key == null || contains(keys(var.policy_assignments), each.value.policy_assignment_key)
      error_message = "policy exemption \"${each.key}\": policy_assignment_key is not a key of policy_assignments."
    }
  }
}
