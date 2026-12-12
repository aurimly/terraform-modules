mock_provider "azurerm" {
  # azurerm 5.x parses referenced resource IDs at plan time — the mock's
  # synthetic IDs must be real ARM IDs.
  mock_resource "azurerm_policy_definition" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/providers/Microsoft.Authorization/policyDefinitions/mock"
    }
  }
  mock_resource "azurerm_policy_set_definition" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/providers/Microsoft.Authorization/policySetDefinitions/mock"
    }
  }
  mock_resource "azurerm_management_group_policy_set_definition" {
    defaults = {
      id = "/providers/Microsoft.Management/managementGroups/mock/providers/Microsoft.Authorization/policySetDefinitions/mock"
    }
  }
  mock_resource "azurerm_management_group_policy_assignment" {
    defaults = {
      id = "/providers/Microsoft.Management/managementGroups/mock/providers/Microsoft.Authorization/policyAssignments/mock"
    }
  }
  mock_resource "azurerm_subscription_policy_assignment" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/providers/Microsoft.Authorization/policyAssignments/mock"
    }
  }
  mock_resource "azurerm_resource_group_policy_assignment" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Authorization/policyAssignments/mock"
    }
  }
  mock_resource "azurerm_management_group_policy_exemption" {
    defaults = {
      id = "/providers/Microsoft.Management/managementGroups/mock/providers/Microsoft.Authorization/policyExemptions/mock"
    }
  }
  mock_resource "azurerm_subscription_policy_exemption" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/providers/Microsoft.Authorization/policyExemptions/mock"
    }
  }
  mock_resource "azurerm_resource_group_policy_exemption" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Authorization/policyExemptions/mock"
    }
  }
}

run "empty" {
  command = plan

  variables {
    policy_definitions     = {}
    policy_set_definitions = {}
    policy_assignments     = {}
    policy_exemptions      = {}
  }

  assert {
    condition     = length(output.policy_definition_ids) == 0 && length(output.policy_set_definition_ids) == 0
    error_message = "no definitions or sets means empty output maps"
  }

  assert {
    condition     = length(output.policy_assignment_ids) == 0 && length(output.policy_exemption_ids) == 0
    error_message = "no assignments or exemptions means empty output maps"
  }
}

run "definitions_both_scopes" {
  command = plan

  variables {
    policy_definitions = {
      "sub-def" = {
        name         = "example-sub-definition"
        display_name = "Example subscription definition"
        description  = "Audits storage accounts"
        policy_rule = jsonencode({
          "if"   = { field = "type", equals = "Microsoft.Storage/storageAccounts" }
          "then" = { effect = "Audit" }
        })
      }
      "mg-def" = {
        name                = "example-mg-definition"
        display_name        = "Example management group definition"
        management_group_id = "/providers/Microsoft.Management/managementGroups/example-platform"
        parameters          = "{\"allowedLocations\":{\"type\":\"Array\",\"metadata\":{\"displayName\":\"Allowed locations\"}}}"
        metadata            = "{\"category\":\"Example\"}"
        policy_rule = jsonencode({
          "if"   = { field = "location", notIn = "[parameters('allowedLocations')]" }
          "then" = { effect = "Deny" }
        })
      }
    }
  }

  assert {
    condition     = length(azurerm_policy_definition.definition) == 2
    error_message = "definitions with and without management_group_id both create the same resource type"
  }

  assert {
    condition     = toset(keys(output.policy_definition_ids)) == toset(["mg-def", "sub-def"])
    error_message = "definition IDs are keyed by input key"
  }
}

run "set_definitions_split" {
  command = plan

  variables {
    policy_definitions = {
      "audit-def" = {
        name         = "example-audit-definition"
        display_name = "Example audit definition"
        policy_rule = jsonencode({
          "if"   = { field = "type", equals = "Microsoft.Storage/storageAccounts" }
          "then" = { effect = "Audit" }
        })
      }
    }
    policy_set_definitions = {
      "sub-set" = {
        name         = "example-sub-set"
        display_name = "Example subscription set"
        definition_groups = {
          "storage" = {
            name         = "storage"
            display_name = "Storage controls"
            category     = "Example"
          }
        }
        definition_references = {
          "built-in-ref" = {
            policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example-built-in"
            reference_id         = "built-in-reference"
            parameter_values     = "{}"
            policy_group_names   = ["storage"]
            version              = "1.0.*"
          }
          "local-ref" = {
            policy_definition_key = "audit-def"
            reference_id          = "local-reference"
            policy_group_names    = ["storage"]
          }
        }
      }
      "mg-set" = {
        name                = "example-mg-set"
        display_name        = "Example management group set"
        management_group_id = "/providers/Microsoft.Management/managementGroups/example-platform"
        definition_references = {
          "local-ref" = {
            policy_definition_key = "audit-def"
          }
        }
      }
    }
  }

  assert {
    condition     = length(azurerm_policy_set_definition.set_definition) == 1
    error_message = "a set without management_group_id lands in the subscription resource"
  }

  assert {
    condition     = length(azurerm_management_group_policy_set_definition.set_definition) == 1
    error_message = "a set with management_group_id lands in the management group resource"
  }

  assert {
    condition     = toset(keys(output.policy_set_definition_ids)) == toset(["mg-set", "sub-set"])
    error_message = "set definition IDs are merged and keyed by input key"
  }
}

run "assignments_three_scopes" {
  command = plan

  variables {
    policy_definitions = {
      "audit-def" = {
        name         = "example-audit-definition"
        display_name = "Example audit definition"
        policy_rule = jsonencode({
          "if"   = { field = "type", equals = "Microsoft.Storage/storageAccounts" }
          "then" = { effect = "Audit" }
        })
      }
    }
    policy_assignments = {
      "mg-assignment" = {
        name                  = "example-mg-assignment"
        scope_type            = "management_group"
        scope_id              = "/providers/Microsoft.Management/managementGroups/example-platform"
        policy_definition_key = "audit-def"
      }
      "sub-assignment" = {
        name                 = "example-sub-assignment"
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example-built-in"
        not_scopes           = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/example-excluded"]
      }
      "rg-assignment" = {
        name                 = "example-rg-assignment"
        scope_type           = "resource_group"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/example-rg"
        policy_definition_id = "/subscriptions/00000000-0000-0000-0000-000000000000/providers/Microsoft.Authorization/policyDefinitions/example-custom"
      }
    }
  }

  assert {
    condition     = length(azurerm_management_group_policy_assignment.mg_assignment) == 1
    error_message = "management_group assignments land in the management group resource"
  }

  assert {
    condition     = length(azurerm_subscription_policy_assignment.sub_assignment) == 1
    error_message = "subscription assignments land in the subscription resource"
  }

  assert {
    condition     = length(azurerm_resource_group_policy_assignment.rg_assignment) == 1
    error_message = "resource_group assignments land in the resource group resource"
  }

  assert {
    condition     = toset(keys(output.policy_assignment_ids)) == toset(["mg-assignment", "rg-assignment", "sub-assignment"])
    error_message = "assignment IDs are merged and keyed by input key"
  }
}

run "assignment_with_identity_and_overrides" {
  command = plan

  variables {
    policy_definitions = {
      "audit-def" = {
        name         = "example-audit-definition"
        display_name = "Example audit definition"
        policy_rule = jsonencode({
          "if"   = { field = "type", equals = "Microsoft.Storage/storageAccounts" }
          "then" = { effect = "Audit" }
        })
      }
    }
    policy_assignments = {
      "system-identity" = {
        name                  = "example-system-identity"
        scope_type            = "subscription"
        scope_id              = "/subscriptions/00000000-0000-0000-0000-000000000000"
        policy_definition_key = "audit-def"
        location              = "westeurope"
        identity = {
          type = "SystemAssigned"
        }
        non_compliance_messages = [
          { content = "Resource is not compliant." }
        ]
        overrides = [
          {
            value = "Audit"
            selectors = [
              { kind = "resourceLocation", in = ["westeurope"], not_in = [] }
            ]
          }
        ]
        resource_selectors = [
          {
            name = "locations"
            selectors = [
              { kind = "resourceLocation", in = ["westeurope"] }
            ]
          }
        ]
      }
      "user-identity" = {
        name                  = "example-user-identity"
        scope_type            = "subscription"
        scope_id              = "/subscriptions/00000000-0000-0000-0000-000000000000"
        policy_definition_key = "audit-def"
        location              = "westeurope"
        identity = {
          type = "UserAssigned"
          identity_ids = [
            "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/example-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/example-identity",
          ]
        }
      }
    }
  }

  assert {
    condition     = length(azurerm_subscription_policy_assignment.sub_assignment) == 2
    error_message = "identity assignments plan"
  }

  assert {
    condition     = contains(keys(output.policy_assignment_principal_ids), "system-identity")
    error_message = "a system-assigned identity exports its principal key"
  }
}

run "assignment_set_key_ok" {
  command = plan

  variables {
    policy_definitions = {
      "audit-def" = {
        name         = "example-audit-definition"
        display_name = "Example audit definition"
        policy_rule = jsonencode({
          "if"   = { field = "type", equals = "Microsoft.Storage/storageAccounts" }
          "then" = { effect = "Audit" }
        })
      }
    }
    policy_set_definitions = {
      "initiative" = {
        name         = "example-initiative"
        display_name = "Example initiative"
        definition_references = {
          "audit" = { policy_definition_key = "audit-def" }
        }
      }
    }
    policy_assignments = {
      "initiative-assignment" = {
        name                      = "example-initiative-assignment"
        scope_type                = "subscription"
        scope_id                  = "/subscriptions/00000000-0000-0000-0000-000000000000"
        policy_set_definition_key = "initiative"
      }
    }
  }

  assert {
    condition     = length(azurerm_subscription_policy_assignment.sub_assignment) == 1
    error_message = "an assignment can reference an in-module initiative by key"
  }
}

run "exemptions_three_scopes" {
  command = plan

  variables {
    policy_definitions = {
      "audit-def" = {
        name         = "example-audit-definition"
        display_name = "Example audit definition"
        policy_rule = jsonencode({
          "if"   = { field = "type", equals = "Microsoft.Storage/storageAccounts" }
          "then" = { effect = "Audit" }
        })
      }
    }
    policy_assignments = {
      "sub-assignment" = {
        name                  = "example-sub-assignment"
        scope_type            = "subscription"
        scope_id              = "/subscriptions/00000000-0000-0000-0000-000000000000"
        policy_definition_key = "audit-def"
      }
    }
    policy_exemptions = {
      "mg-waiver" = {
        name                 = "example-mg-waiver"
        scope_type           = "management_group"
        scope_id             = "/providers/Microsoft.Management/managementGroups/example-platform"
        exemption_category   = "Waiver"
        policy_assignment_id = "/providers/Microsoft.Management/managementGroups/example-platform/providers/Microsoft.Authorization/policyAssignments/example-mg-assignment"
        expires_on           = "2027-01-01T00:00:00Z"
      }
      "sub-mitigated" = {
        name                            = "example-sub-exemption"
        scope_type                      = "subscription"
        scope_id                        = "/subscriptions/00000000-0000-0000-0000-000000000000"
        exemption_category              = "Mitigated"
        policy_assignment_key           = "sub-assignment"
        display_name                    = "Example subscription exemption"
        description                     = "Mitigated until the initiative is fixed"
        policy_definition_reference_ids = ["audit-reference"]
      }
      "rg-waiver" = {
        name                 = "example-rg-waiver"
        scope_type           = "resource_group"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/example-rg"
        exemption_category   = "Waiver"
        policy_assignment_id = "/subscriptions/00000000-0000-0000-0000-000000000000/providers/Microsoft.Authorization/policyAssignments/example-sub-assignment"
      }
    }
  }

  assert {
    condition     = length(azurerm_management_group_policy_exemption.mg_exemption) == 1
    error_message = "management group exemptions plan"
  }

  assert {
    condition     = length(azurerm_subscription_policy_exemption.sub_exemption) == 1
    error_message = "subscription exemptions plan and can reference an assignment by key"
  }

  assert {
    condition     = length(azurerm_resource_group_policy_exemption.rg_exemption) == 1
    error_message = "resource group exemptions plan"
  }

  assert {
    condition     = toset(keys(output.policy_exemption_ids)) == toset(["mg-waiver", "rg-waiver", "sub-mitigated"])
    error_message = "exemption IDs are merged and keyed by input key"
  }
}

run "exemption_date_only_ok" {
  command = plan

  variables {
    policy_exemptions = {
      "date-only" = {
        name                 = "example-date-only"
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        exemption_category   = "Waiver"
        policy_assignment_id = "/subscriptions/00000000-0000-0000-0000-000000000000/providers/Microsoft.Authorization/policyAssignments/example-sub-assignment"
        expires_on           = "2027-01-01"
      }
    }
  }

  assert {
    condition     = length(azurerm_subscription_policy_exemption.sub_exemption) == 1
    error_message = "the provider accepts a date-only expires_on, so the module does too"
  }
}

run "same_name_different_scopes_ok" {
  command = plan

  variables {
    policy_definitions = {
      "subscription" = {
        name         = "example-duplicate-name"
        display_name = "Example subscription definition"
        policy_rule = jsonencode({
          "if"   = { field = "type", equals = "Microsoft.Storage/storageAccounts" }
          "then" = { effect = "Audit" }
        })
      }
      "management-group" = {
        name                = "example-duplicate-name"
        display_name        = "Example management group definition"
        management_group_id = "/providers/Microsoft.Management/managementGroups/example-platform"
        policy_rule = jsonencode({
          "if"   = { field = "type", equals = "Microsoft.Storage/storageAccounts" }
          "then" = { effect = "Audit" }
        })
      }
    }
  }

  assert {
    condition     = length(azurerm_policy_definition.definition) == 2
    error_message = "the same name in different scopes is allowed"
  }
}

run "definition_name_empty_fail" {
  command = plan

  variables {
    policy_definitions = {
      "bad" = {
        name         = ""
        display_name = "Example definition"
        policy_rule  = jsonencode({ "if" = {}, "then" = {} })
      }
    }
  }

  expect_failures = [var.policy_definitions]
}

run "definition_name_long_fail" {
  command = plan

  variables {
    policy_definitions = {
      "bad" = {
        name         = join("", [for i in range(65) : "a"])
        display_name = "Example definition"
        policy_rule  = jsonencode({ "if" = {}, "then" = {} })
      }
    }
  }

  expect_failures = [var.policy_definitions]
}

run "definition_name_forbidden_fail" {
  command = plan

  variables {
    policy_definitions = {
      "bad" = {
        name         = "example#name"
        display_name = "Example definition"
        policy_rule  = jsonencode({ "if" = {}, "then" = {} })
      }
    }
  }

  expect_failures = [var.policy_definitions]
}

run "definition_name_trailing_dot_fail" {
  command = plan

  variables {
    policy_definitions = {
      "bad" = {
        name         = "example-name."
        display_name = "Example definition"
        policy_rule  = jsonencode({ "if" = {}, "then" = {} })
      }
    }
  }

  expect_failures = [var.policy_definitions]
}

run "definition_name_trailing_space_fail" {
  command = plan

  variables {
    policy_definitions = {
      "bad" = {
        name         = "example-name "
        display_name = "Example definition"
        policy_rule  = jsonencode({ "if" = {}, "then" = {} })
      }
    }
  }

  expect_failures = [var.policy_definitions]
}

run "definition_display_empty_fail" {
  command = plan

  variables {
    policy_definitions = {
      "bad" = {
        name         = "example-definition"
        display_name = ""
        policy_rule  = jsonencode({ "if" = {}, "then" = {} })
      }
    }
  }

  expect_failures = [var.policy_definitions]
}

run "definition_display_long_fail" {
  command = plan

  variables {
    policy_definitions = {
      "bad" = {
        name         = "example-definition"
        display_name = join("", [for i in range(129) : "a"])
        policy_rule  = jsonencode({ "if" = {}, "then" = {} })
      }
    }
  }

  expect_failures = [var.policy_definitions]
}

run "definition_mode_bad_fail" {
  command = plan

  variables {
    policy_definitions = {
      "bad" = {
        name         = "example-definition"
        display_name = "Example definition"
        policy_rule  = jsonencode({ "if" = {}, "then" = {} })
        mode         = "all"
      }
    }
  }

  expect_failures = [var.policy_definitions]
}

run "definition_rule_not_json_fail" {
  command = plan

  variables {
    policy_definitions = {
      "bad" = {
        name         = "example-definition"
        display_name = "Example definition"
        policy_rule  = "not json"
      }
    }
  }

  expect_failures = [var.policy_definitions]
}

run "definition_rule_missing_keys_fail" {
  command = plan

  variables {
    policy_definitions = {
      "bad" = {
        name         = "example-definition"
        display_name = "Example definition"
        policy_rule  = "{\"if\":{}}"
      }
    }
  }

  expect_failures = [var.policy_definitions]
}

run "definition_parameters_not_json_fail" {
  command = plan

  variables {
    policy_definitions = {
      "bad" = {
        name         = "example-definition"
        display_name = "Example definition"
        policy_rule  = jsonencode({ "if" = {}, "then" = {} })
        parameters   = "not json"
      }
    }
  }

  expect_failures = [var.policy_definitions]
}

run "definition_metadata_not_json_fail" {
  command = plan

  variables {
    policy_definitions = {
      "bad" = {
        name         = "example-definition"
        display_name = "Example definition"
        policy_rule  = jsonencode({ "if" = {}, "then" = {} })
        metadata     = "not json"
      }
    }
  }

  expect_failures = [var.policy_definitions]
}

run "definition_management_group_bad_fail" {
  command = plan

  variables {
    policy_definitions = {
      "bad" = {
        name                = "example-definition"
        display_name        = "Example definition"
        policy_rule         = jsonencode({ "if" = {}, "then" = {} })
        management_group_id = "/subscriptions/00000000-0000-0000-0000-000000000000"
      }
    }
  }

  expect_failures = [var.policy_definitions]
}

run "definition_duplicate_name_fail" {
  command = plan

  variables {
    policy_definitions = {
      "one" = {
        name         = "example-duplicate"
        display_name = "Duplicate one"
        policy_rule  = jsonencode({ "if" = {}, "then" = {} })
      }
      "two" = {
        name         = "Example-Duplicate"
        display_name = "Duplicate two"
        policy_rule  = jsonencode({ "if" = {}, "then" = {} })
      }
    }
  }

  expect_failures = [var.policy_definitions]
}

run "set_name_empty_fail" {
  command = plan

  variables {
    policy_set_definitions = {
      "bad" = {
        name                  = ""
        display_name          = "Example set"
        definition_references = { "ref" = { policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example" } }
      }
    }
  }

  expect_failures = [var.policy_set_definitions]
}

run "set_name_long_fail" {
  command = plan

  variables {
    policy_set_definitions = {
      "bad" = {
        name                  = join("", [for i in range(65) : "a"])
        display_name          = "Example set"
        definition_references = { "ref" = { policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example" } }
      }
    }
  }

  expect_failures = [var.policy_set_definitions]
}

run "set_name_forbidden_fail" {
  command = plan

  variables {
    policy_set_definitions = {
      "bad" = {
        name                  = "example#set"
        display_name          = "Example set"
        definition_references = { "ref" = { policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example" } }
      }
    }
  }

  expect_failures = [var.policy_set_definitions]
}

run "set_name_trailing_dot_fail" {
  command = plan

  variables {
    policy_set_definitions = {
      "bad" = {
        name                  = "example-set."
        display_name          = "Example set"
        definition_references = { "ref" = { policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example" } }
      }
    }
  }

  expect_failures = [var.policy_set_definitions]
}

run "set_display_empty_fail" {
  command = plan

  variables {
    policy_set_definitions = {
      "bad" = {
        name                  = "example-set"
        display_name          = ""
        definition_references = { "ref" = { policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example" } }
      }
    }
  }

  expect_failures = [var.policy_set_definitions]
}

run "set_display_long_fail" {
  command = plan

  variables {
    policy_set_definitions = {
      "bad" = {
        name                  = "example-set"
        display_name          = join("", [for i in range(129) : "a"])
        definition_references = { "ref" = { policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example" } }
      }
    }
  }

  expect_failures = [var.policy_set_definitions]
}

run "set_references_empty_fail" {
  command = plan

  variables {
    policy_set_definitions = {
      "bad" = {
        name                  = "example-set"
        display_name          = "Example set"
        definition_references = {}
      }
    }
  }

  expect_failures = [var.policy_set_definitions]
}

run "set_reference_both_fail" {
  command = plan

  variables {
    policy_set_definitions = {
      "bad" = {
        name                  = "example-set"
        display_name          = "Example set"
        definition_references = { "ref" = { policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example", policy_definition_key = "example" } }
      }
    }
  }

  expect_failures = [var.policy_set_definitions]
}

run "set_reference_neither_fail" {
  command = plan

  variables {
    policy_set_definitions = {
      "bad" = {
        name                  = "example-set"
        display_name          = "Example set"
        definition_references = { "ref" = {} }
      }
    }
  }

  expect_failures = [var.policy_set_definitions]
}

run "set_reference_bad_id_fail" {
  command = plan

  variables {
    policy_set_definitions = {
      "bad" = {
        name                  = "example-set"
        display_name          = "Example set"
        definition_references = { "ref" = { policy_definition_id = "not-a-definition-id" } }
      }
    }
  }

  expect_failures = [var.policy_set_definitions]
}

run "set_version_bad_fail" {
  command = plan

  variables {
    policy_set_definitions = {
      "bad" = {
        name                  = "example-set"
        display_name          = "Example set"
        definition_references = { "ref" = { policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example", version = "1.2.3" } }
      }
    }
  }

  expect_failures = [var.policy_set_definitions]
}

run "set_reference_duplicate_fail" {
  command = plan

  variables {
    policy_set_definitions = {
      "bad" = {
        name                  = "example-set"
        display_name          = "Example set"
        definition_references = { "one" = { policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example", reference_id = "same" }, "two" = { policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example", reference_id = "same" } }
      }
    }
  }

  expect_failures = [var.policy_set_definitions]
}

run "set_group_undefined_fail" {
  command = plan

  variables {
    policy_set_definitions = {
      "bad" = {
        name                  = "example-set"
        display_name          = "Example set"
        definition_references = { "ref" = { policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example", policy_group_names = ["missing-group"] } }
      }
    }
  }

  expect_failures = [var.policy_set_definitions]
}

run "set_parameter_values_not_json_fail" {
  command = plan

  variables {
    policy_set_definitions = {
      "bad" = {
        name                  = "example-set"
        display_name          = "Example set"
        definition_references = { "ref" = { policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example", parameter_values = "not json" } }
      }
    }
  }

  expect_failures = [var.policy_set_definitions]
}

run "set_parameters_not_json_fail" {
  command = plan

  variables {
    policy_set_definitions = {
      "bad" = {
        name                  = "example-set"
        display_name          = "Example set"
        definition_references = { "ref" = { policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example" } }
        parameters            = "not json"
      }
    }
  }

  expect_failures = [var.policy_set_definitions]
}

run "set_metadata_not_json_fail" {
  command = plan

  variables {
    policy_set_definitions = {
      "bad" = {
        name                  = "example-set"
        display_name          = "Example set"
        definition_references = { "ref" = { policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example" } }
        metadata              = "not json"
      }
    }
  }

  expect_failures = [var.policy_set_definitions]
}

run "set_management_group_bad_fail" {
  command = plan

  variables {
    policy_set_definitions = {
      "bad" = {
        name                  = "example-set"
        display_name          = "Example set"
        definition_references = { "ref" = { policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example" } }
        management_group_id   = "/subscriptions/00000000-0000-0000-0000-000000000000"
      }
    }
  }

  expect_failures = [var.policy_set_definitions]
}

run "set_dangling_key_fail" {
  command = plan

  variables {
    policy_set_definitions = {
      "bad" = {
        name                  = "example-dangling"
        display_name          = "Dangling key"
        definition_references = { "ref" = { policy_definition_key = "missing" } }
      }
    }
  }

  expect_failures = [azurerm_policy_set_definition.set_definition["bad"]]
}

run "assignment_scope_type_bad_fail" {
  command = plan

  variables {
    policy_assignments = {
      "bad" = {
        name                 = "example-bad"
        scope_type           = "tenant"
        scope_id             = "/"
        policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example"
      }
    }
  }

  expect_failures = [var.policy_assignments]
}

run "assignment_scope_management_group_bad_fail" {
  command = plan

  variables {
    policy_assignments = {
      "bad" = {
        name                 = "example-bad"
        scope_type           = "management_group"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example"
      }
    }
  }

  expect_failures = [var.policy_assignments]
}

run "assignment_scope_subscription_bad_fail" {
  command = plan

  variables {
    policy_assignments = {
      "bad" = {
        name                 = "example-bad"
        scope_type           = "subscription"
        scope_id             = "/subscriptions/not-a-guid"
        policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example"
      }
    }
  }

  expect_failures = [var.policy_assignments]
}

run "assignment_scope_resource_group_bad_fail" {
  command = plan

  variables {
    policy_assignments = {
      "bad" = {
        name                 = "example-bad"
        scope_type           = "resource_group"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example"
      }
    }
  }

  expect_failures = [var.policy_assignments]
}

run "assignment_name_management_group_long_fail" {
  command = plan

  variables {
    policy_assignments = {
      "bad" = {
        name                 = join("", [for i in range(25) : "a"])
        scope_type           = "management_group"
        scope_id             = "/providers/Microsoft.Management/managementGroups/example-platform"
        policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example"
      }
    }
  }

  expect_failures = [var.policy_assignments]
}

run "assignment_name_subscription_long_fail" {
  command = plan

  variables {
    policy_assignments = {
      "bad" = {
        name                 = join("", [for i in range(65) : "a"])
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example"
      }
    }
  }

  expect_failures = [var.policy_assignments]
}

run "assignment_name_forbidden_fail" {
  command = plan

  variables {
    policy_assignments = {
      "bad" = {
        name                 = "example#name"
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example"
      }
    }
  }

  expect_failures = [var.policy_assignments]
}

run "assignment_name_trailing_dot_fail" {
  command = plan

  variables {
    policy_assignments = {
      "bad" = {
        name                 = "example-name."
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example"
      }
    }
  }

  expect_failures = [var.policy_assignments]
}

run "assignment_name_trailing_space_fail" {
  command = plan

  variables {
    policy_assignments = {
      "bad" = {
        name                 = "example-name "
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example"
      }
    }
  }

  expect_failures = [var.policy_assignments]
}

run "assignment_name_whitespace_fail" {
  command = plan

  variables {
    policy_assignments = {
      "bad" = {
        name                 = "   "
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example"
      }
    }
  }

  expect_failures = [var.policy_assignments]
}

run "assignment_reference_none_fail" {
  command = plan

  variables {
    policy_assignments = {
      "bad" = {
        name       = "example-bad"
        scope_type = "subscription"
        scope_id   = "/subscriptions/00000000-0000-0000-0000-000000000000"
      }
    }
  }

  expect_failures = [var.policy_assignments]
}

run "assignment_reference_two_fail" {
  command = plan

  variables {
    policy_assignments = {
      "bad" = {
        name                  = "example-bad"
        scope_type            = "subscription"
        scope_id              = "/subscriptions/00000000-0000-0000-0000-000000000000"
        policy_definition_id  = "/providers/Microsoft.Authorization/policyDefinitions/example"
        policy_definition_key = "example"
      }
    }
  }

  expect_failures = [var.policy_assignments]
}

run "assignment_definition_id_bad_fail" {
  command = plan

  variables {
    policy_assignments = {
      "bad" = {
        name                 = "example-bad"
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        policy_definition_id = "not-an-id"
      }
    }
  }

  expect_failures = [var.policy_assignments]
}

run "assignment_identity_without_location_fail" {
  command = plan

  variables {
    policy_assignments = {
      "bad" = {
        name                 = "example-bad"
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example"
        identity             = { type = "SystemAssigned" }
      }
    }
  }

  expect_failures = [var.policy_assignments]
}

run "assignment_identity_type_bad_fail" {
  command = plan

  variables {
    policy_assignments = {
      "bad" = {
        name                 = "example-bad"
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example"
        location             = "westeurope"
        identity             = { type = "None" }
      }
    }
  }

  expect_failures = [var.policy_assignments]
}

run "assignment_identity_user_empty_fail" {
  command = plan

  variables {
    policy_assignments = {
      "bad" = {
        name                 = "example-bad"
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example"
        location             = "westeurope"
        identity             = { type = "UserAssigned" }
      }
    }
  }

  expect_failures = [var.policy_assignments]
}

run "assignment_identity_system_with_ids_fail" {
  command = plan

  variables {
    policy_assignments = {
      "bad" = {
        name                 = "example-bad"
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example"
        location             = "westeurope"
        identity             = { type = "SystemAssigned", identity_ids = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/example-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/example-identity"] }
      }
    }
  }

  expect_failures = [var.policy_assignments]
}

run "assignment_identity_bad_id_fail" {
  command = plan

  variables {
    policy_assignments = {
      "bad" = {
        name                 = "example-bad"
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example"
        location             = "westeurope"
        identity             = { type = "UserAssigned", identity_ids = ["not-an-identity-id"] }
      }
    }
  }

  expect_failures = [var.policy_assignments]
}

run "assignment_display_empty_fail" {
  command = plan

  variables {
    policy_assignments = {
      "bad" = {
        name                 = "example-bad"
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example"
        display_name         = ""
      }
    }
  }

  expect_failures = [var.policy_assignments]
}

run "assignment_display_long_fail" {
  command = plan

  variables {
    policy_assignments = {
      "bad" = {
        name                 = "example-bad"
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example"
        display_name         = join("", [for i in range(129) : "a"])
      }
    }
  }

  expect_failures = [var.policy_assignments]
}

run "assignment_parameters_not_json_fail" {
  command = plan

  variables {
    policy_assignments = {
      "bad" = {
        name                 = "example-bad"
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example"
        parameters           = "not json"
      }
    }
  }

  expect_failures = [var.policy_assignments]
}

run "assignment_metadata_not_json_fail" {
  command = plan

  variables {
    policy_assignments = {
      "bad" = {
        name                 = "example-bad"
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example"
        metadata             = "not json"
      }
    }
  }

  expect_failures = [var.policy_assignments]
}

run "assignment_non_compliance_content_empty_fail" {
  command = plan

  variables {
    policy_assignments = {
      "bad" = {
        name                    = "example-bad"
        scope_type              = "subscription"
        scope_id                = "/subscriptions/00000000-0000-0000-0000-000000000000"
        policy_definition_id    = "/providers/Microsoft.Authorization/policyDefinitions/example"
        non_compliance_messages = [{ content = "" }]
      }
    }
  }

  expect_failures = [var.policy_assignments]
}

run "assignment_non_compliance_reference_empty_fail" {
  command = plan

  variables {
    policy_assignments = {
      "bad" = {
        name                    = "example-bad"
        scope_type              = "subscription"
        scope_id                = "/subscriptions/00000000-0000-0000-0000-000000000000"
        policy_definition_id    = "/providers/Microsoft.Authorization/policyDefinitions/example"
        non_compliance_messages = [{ content = "not compliant", policy_definition_reference_id = "" }]
      }
    }
  }

  expect_failures = [var.policy_assignments]
}

run "assignment_override_value_empty_fail" {
  command = plan

  variables {
    policy_assignments = {
      "bad" = {
        name                 = "example-bad"
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example"
        overrides            = [{ value = "" }]
      }
    }
  }

  expect_failures = [var.policy_assignments]
}

run "assignment_override_kind_bad_fail" {
  command = plan

  variables {
    policy_assignments = {
      "bad" = {
        name                 = "example-bad"
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example"
        overrides            = [{ value = "Audit", selectors = [{ kind = "badKind", in = ["example"] }] }]
      }
    }
  }

  expect_failures = [var.policy_assignments]
}

run "assignment_override_both_fail" {
  command = plan

  variables {
    policy_assignments = {
      "bad" = {
        name                 = "example-bad"
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example"
        overrides            = [{ value = "Audit", selectors = [{ kind = "resourceLocation", in = ["westeurope"], not_in = ["northeurope"] }] }]
      }
    }
  }

  expect_failures = [var.policy_assignments]
}

run "assignment_resource_selector_empty_fail" {
  command = plan

  variables {
    policy_assignments = {
      "bad" = {
        name                 = "example-bad"
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example"
        resource_selectors   = [{ name = "empty", selectors = [] }]
      }
    }
  }

  expect_failures = [var.policy_assignments]
}

run "assignment_resource_selector_kind_bad_fail" {
  command = plan

  variables {
    policy_assignments = {
      "bad" = {
        name                 = "example-bad"
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example"
        resource_selectors   = [{ name = "kind", selectors = [{ kind = "badKind", in = ["example"] }] }]
      }
    }
  }

  expect_failures = [var.policy_assignments]
}

run "assignment_resource_selector_both_fail" {
  command = plan

  variables {
    policy_assignments = {
      "bad" = {
        name                 = "example-bad"
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example"
        resource_selectors   = [{ name = "both", selectors = [{ kind = "resourceLocation", in = ["westeurope"], not_in = ["northeurope"] }] }]
      }
    }
  }

  expect_failures = [var.policy_assignments]
}

run "assignment_resource_selector_too_many_fail" {
  command = plan

  variables {
    policy_assignments = {
      "bad" = {
        name                 = "example-bad"
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example"
        resource_selectors   = [{ name = "many", selectors = [{ kind = "resourceLocation", in = [for i in range(51) : "value-${i}"] }] }]
      }
    }
  }

  expect_failures = [var.policy_assignments]
}

run "assignment_duplicate_identity_fail" {
  command = plan

  variables {
    policy_assignments = {
      "one" = {
        name                 = "example-bad"
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example"
      }
      "two" = {
        name                 = "Example-Bad"
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/example"
      }
    }
  }

  expect_failures = [var.policy_assignments]
}

run "assignment_dangling_key_fail" {
  command = plan

  variables {
    policy_assignments = {
      "bad" = {
        name                  = "example-dangling"
        scope_type            = "subscription"
        scope_id              = "/subscriptions/00000000-0000-0000-0000-000000000000"
        policy_definition_key = "missing"
      }
    }
  }

  expect_failures = [azurerm_subscription_policy_assignment.sub_assignment["bad"]]
}

run "exemption_scope_type_bad_fail" {
  command = plan

  variables {
    policy_exemptions = {
      "bad" = {
        name                 = "example-bad"
        scope_type           = "tenant"
        scope_id             = "/"
        exemption_category   = "Waiver"
        policy_assignment_id = "/providers/Microsoft.Authorization/policyAssignments/example"
      }
    }
  }

  expect_failures = [var.policy_exemptions]
}

run "exemption_scope_bad_fail" {
  command = plan

  variables {
    policy_exemptions = {
      "bad" = {
        name                 = "example-bad"
        scope_type           = "subscription"
        scope_id             = "/subscriptions/not-a-guid"
        exemption_category   = "Waiver"
        policy_assignment_id = "/providers/Microsoft.Authorization/policyAssignments/example"
      }
    }
  }

  expect_failures = [var.policy_exemptions]
}

run "exemption_name_long_fail" {
  command = plan

  variables {
    policy_exemptions = {
      "bad" = {
        name                 = join("", [for i in range(65) : "a"])
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        exemption_category   = "Waiver"
        policy_assignment_id = "/providers/Microsoft.Authorization/policyAssignments/example"
      }
    }
  }

  expect_failures = [var.policy_exemptions]
}

run "exemption_name_forbidden_fail" {
  command = plan

  variables {
    policy_exemptions = {
      "bad" = {
        name                 = "example#name"
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        exemption_category   = "Waiver"
        policy_assignment_id = "/providers/Microsoft.Authorization/policyAssignments/example"
      }
    }
  }

  expect_failures = [var.policy_exemptions]
}

run "exemption_name_trailing_dot_fail" {
  command = plan

  variables {
    policy_exemptions = {
      "bad" = {
        name                 = "example-name."
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        exemption_category   = "Waiver"
        policy_assignment_id = "/providers/Microsoft.Authorization/policyAssignments/example"
      }
    }
  }

  expect_failures = [var.policy_exemptions]
}

run "exemption_category_bad_fail" {
  command = plan

  variables {
    policy_exemptions = {
      "bad" = {
        name                 = "example-bad"
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        exemption_category   = "waiver"
        policy_assignment_id = "/providers/Microsoft.Authorization/policyAssignments/example"
      }
    }
  }

  expect_failures = [var.policy_exemptions]
}

run "exemption_assignment_none_fail" {
  command = plan

  variables {
    policy_exemptions = {
      "bad" = {
        name               = "example-bad"
        scope_type         = "subscription"
        scope_id           = "/subscriptions/00000000-0000-0000-0000-000000000000"
        exemption_category = "Waiver"
      }
    }
  }

  expect_failures = [var.policy_exemptions]
}

run "exemption_assignment_both_fail" {
  command = plan

  variables {
    policy_exemptions = {
      "bad" = {
        name                  = "example-bad"
        scope_type            = "subscription"
        scope_id              = "/subscriptions/00000000-0000-0000-0000-000000000000"
        exemption_category    = "Waiver"
        policy_assignment_id  = "/providers/Microsoft.Authorization/policyAssignments/example"
        policy_assignment_key = "example"
      }
    }
  }

  expect_failures = [var.policy_exemptions]
}

run "exemption_assignment_bad_fail" {
  command = plan

  variables {
    policy_exemptions = {
      "bad" = {
        name                 = "example-bad"
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        exemption_category   = "Waiver"
        policy_assignment_id = "not-an-assignment-id"
      }
    }
  }

  expect_failures = [var.policy_exemptions]
}

run "exemption_expires_bad_fail" {
  command = plan

  variables {
    policy_exemptions = {
      "bad" = {
        name                 = "example-bad"
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        exemption_category   = "Waiver"
        policy_assignment_id = "/providers/Microsoft.Authorization/policyAssignments/example"
        expires_on           = "next-year"
      }
    }
  }

  expect_failures = [var.policy_exemptions]
}

run "exemption_display_empty_fail" {
  command = plan

  variables {
    policy_exemptions = {
      "bad" = {
        name                 = "example-bad"
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        exemption_category   = "Waiver"
        policy_assignment_id = "/providers/Microsoft.Authorization/policyAssignments/example"
        display_name         = ""
      }
    }
  }

  expect_failures = [var.policy_exemptions]
}

run "exemption_display_long_fail" {
  command = plan

  variables {
    policy_exemptions = {
      "bad" = {
        name                 = "example-bad"
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        exemption_category   = "Waiver"
        policy_assignment_id = "/providers/Microsoft.Authorization/policyAssignments/example"
        display_name         = join("", [for i in range(129) : "a"])
      }
    }
  }

  expect_failures = [var.policy_exemptions]
}

run "exemption_description_empty_fail" {
  command = plan

  variables {
    policy_exemptions = {
      "bad" = {
        name                 = "example-bad"
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        exemption_category   = "Waiver"
        policy_assignment_id = "/providers/Microsoft.Authorization/policyAssignments/example"
        description          = ""
      }
    }
  }

  expect_failures = [var.policy_exemptions]
}

run "exemption_description_long_fail" {
  command = plan

  variables {
    policy_exemptions = {
      "bad" = {
        name                 = "example-bad"
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        exemption_category   = "Waiver"
        policy_assignment_id = "/providers/Microsoft.Authorization/policyAssignments/example"
        description          = join("", [for i in range(513) : "a"])
      }
    }
  }

  expect_failures = [var.policy_exemptions]
}

run "exemption_reference_empty_fail" {
  command = plan

  variables {
    policy_exemptions = {
      "bad" = {
        name                            = "example-bad"
        scope_type                      = "subscription"
        scope_id                        = "/subscriptions/00000000-0000-0000-0000-000000000000"
        exemption_category              = "Waiver"
        policy_assignment_id            = "/providers/Microsoft.Authorization/policyAssignments/example"
        policy_definition_reference_ids = [""]
      }
    }
  }

  expect_failures = [var.policy_exemptions]
}

run "exemption_metadata_bad_fail" {
  command = plan

  variables {
    policy_exemptions = {
      "bad" = {
        name                 = "example-bad"
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        exemption_category   = "Waiver"
        policy_assignment_id = "/providers/Microsoft.Authorization/policyAssignments/example"
        metadata             = "not json"
      }
    }
  }

  expect_failures = [var.policy_exemptions]
}

run "exemption_duplicate_identity_fail" {
  command = plan

  variables {
    policy_exemptions = {
      "one" = {
        name                 = "example-bad"
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        exemption_category   = "Waiver"
        policy_assignment_id = "/providers/Microsoft.Authorization/policyAssignments/example"
      }
      "two" = {
        name                 = "Example-Bad"
        scope_type           = "subscription"
        scope_id             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        exemption_category   = "Waiver"
        policy_assignment_id = "/providers/Microsoft.Authorization/policyAssignments/example"
      }
    }
  }

  expect_failures = [var.policy_exemptions]
}

run "exemption_dangling_key_fail" {
  command = plan

  variables {
    policy_exemptions = {
      "bad" = {
        name                  = "example-dangling"
        scope_type            = "subscription"
        scope_id              = "/subscriptions/00000000-0000-0000-0000-000000000000"
        exemption_category    = "Waiver"
        policy_assignment_key = "missing"
      }
    }
  }

  expect_failures = [azurerm_subscription_policy_exemption.sub_exemption["bad"]]
}
