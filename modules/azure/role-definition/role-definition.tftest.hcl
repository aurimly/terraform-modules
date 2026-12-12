mock_provider "azurerm" {
  # azurerm 5.x parses referenced resource IDs at plan time — the mock's
  # synthetic IDs must be real ARM IDs.
  mock_resource "azurerm_role_definition" {
    defaults = {
      id                          = "/subscriptions/00000000-0000-0000-0000-000000000000/providers/Microsoft.Authorization/roleDefinitions/00000000-0000-0000-0000-000000000001|/subscriptions/00000000-0000-0000-0000-000000000000"
      role_definition_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/providers/Microsoft.Authorization/roleDefinitions/00000000-0000-0000-0000-000000000001"
    }
  }
}

run "empty" {
  command = plan

  variables {
    role_definitions = {}
  }

  assert {
    condition     = length(output.role_definition_ids) == 0
    error_message = "no role definitions means an empty output map"
  }
}

run "subscription_role" {
  command = plan

  variables {
    role_definitions = {
      "reader" = {
        name        = "example-reader"
        scope       = "/subscriptions/00000000-0000-0000-0000-000000000000"
        description = "Example subscription-scoped custom role"
        permissions = [
          {
            actions = ["Microsoft.Resources/subscriptions/resourceGroups/read"]
          }
        ]
      }
    }
  }

  assert {
    condition     = length(azurerm_role_definition.role_definition) == 1
    error_message = "one entry creates one role definition"
  }

  assert {
    condition     = output.role_definition_resource_ids["reader"] == "/subscriptions/00000000-0000-0000-0000-000000000000/providers/Microsoft.Authorization/roleDefinitions/00000000-0000-0000-0000-000000000001"
    error_message = "resource IDs are exported keyed by input key"
  }
}

run "management_group_role_with_assignable_scope" {
  command = plan

  variables {
    role_definitions = {
      "mg-role" = {
        name              = "example-mg-role"
        scope             = "/providers/Microsoft.Management/managementGroups/example-platform"
        description       = "Example management group role"
        assignable_scopes = ["/providers/Microsoft.Management/managementGroups/example-platform", "/subscriptions/00000000-0000-0000-0000-000000000000"]
        permissions = [
          {
            actions = ["Microsoft.Insights/alertRules/*"]
          }
        ]
      }
    }
  }

  assert {
    condition     = length(azurerm_role_definition.role_definition) == 1
    error_message = "a management group scope is accepted"
  }
}

run "data_actions_role" {
  command = plan

  variables {
    role_definitions = {
      "blob-reader" = {
        name  = "example-blob-reader"
        scope = "/subscriptions/00000000-0000-0000-0000-000000000000"
        permissions = [
          {
            data_actions = ["Microsoft.Storage/storageAccounts/blobServices/containers/blobs/read"]
          }
        ]
      }
    }
  }

  assert {
    condition     = length(azurerm_role_definition.role_definition) == 1
    error_message = "a data-actions-only role is a valid definition"
  }
}

run "default_assignable_scopes" {
  command = plan

  variables {
    role_definitions = {
      "default-scopes" = {
        name  = "example-default-scopes"
        scope = "/subscriptions/00000000-0000-0000-0000-000000000000"
        permissions = [
          {
            actions = ["*"]
          }
        ]
      }
    }
  }

  assert {
    condition     = toset(keys(output.role_definition_ids)) == toset(["default-scopes"])
    error_message = "omitting assignable_scopes keeps the provider default"
  }
}

run "explicit_role_definition_id" {
  command = plan

  variables {
    role_definitions = {
      "pinned" = {
        name               = "example-pinned"
        scope              = "/subscriptions/00000000-0000-0000-0000-000000000000"
        role_definition_id = "ABCDEF12-3456-7890-ABCD-EF1234567890"
        permissions = [
          {
            actions = ["Microsoft.Compute/virtualMachines/read"]
          }
        ]
      }
    }
  }

  assert {
    condition     = toset(keys(output.role_definition_ids)) == toset(["pinned"])
    error_message = "an explicit role_definition_id is accepted (any hex casing)"
  }
}

run "name_empty_fail" {
  command = plan

  variables {
    role_definitions = {
      "bad" = {
        name        = ""
        scope       = "/subscriptions/00000000-0000-0000-0000-000000000000"
        permissions = [{ actions = ["*"] }]
      }
    }
  }

  expect_failures = [var.role_definitions]
}

run "name_too_long_fail" {
  command = plan

  variables {
    role_definitions = {
      "bad" = {
        name        = join("", [for i in range(513) : "a"])
        scope       = "/subscriptions/00000000-0000-0000-0000-000000000000"
        permissions = [{ actions = ["*"] }]
      }
    }
  }

  expect_failures = [var.role_definitions]
}

run "duplicate_names_fail" {
  command = plan

  variables {
    role_definitions = {
      "one" = {
        name        = "example-role"
        scope       = "/subscriptions/00000000-0000-0000-0000-000000000000"
        permissions = [{ actions = ["*"] }]
      }
      "two" = {
        name        = "Example-Role"
        scope       = "/subscriptions/00000000-0000-0000-0000-000000000000"
        permissions = [{ actions = ["*"] }]
      }
    }
  }

  expect_failures = [var.role_definitions]
}

run "description_empty_fail" {
  command = plan

  variables {
    role_definitions = {
      "bad" = {
        name        = "example-role"
        scope       = "/subscriptions/00000000-0000-0000-0000-000000000000"
        description = ""
        permissions = [{ actions = ["*"] }]
      }
    }
  }

  expect_failures = [var.role_definitions]
}

run "description_too_long_fail" {
  command = plan

  variables {
    role_definitions = {
      "bad" = {
        name        = "example-role"
        scope       = "/subscriptions/00000000-0000-0000-0000-000000000000"
        description = "${join("", [for i in range(1024) : "aa"])}a"
        permissions = [{ actions = ["*"] }]
      }
    }
  }

  expect_failures = [var.role_definitions]
}

run "scope_resource_group_fail" {
  command = plan

  variables {
    role_definitions = {
      "bad" = {
        name        = "example-role"
        scope       = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/example-rg"
        permissions = [{ actions = ["*"] }]
      }
    }
  }

  expect_failures = [var.role_definitions]
}

run "scope_empty_fail" {
  command = plan

  variables {
    role_definitions = {
      "bad" = {
        name        = "example-role"
        scope       = ""
        permissions = [{ actions = ["*"] }]
      }
    }
  }

  expect_failures = [var.role_definitions]
}

run "scope_root_fail" {
  command = plan

  variables {
    role_definitions = {
      "bad" = {
        name        = "example-role"
        scope       = "/"
        permissions = [{ actions = ["*"] }]
      }
    }
  }

  expect_failures = [var.role_definitions]
}

run "role_definition_id_bad_fail" {
  command = plan

  variables {
    role_definitions = {
      "bad" = {
        name               = "example-role"
        scope              = "/subscriptions/00000000-0000-0000-0000-000000000000"
        role_definition_id = "not-a-uuid"
        permissions        = [{ actions = ["*"] }]
      }
    }
  }

  expect_failures = [var.role_definitions]
}

run "duplicate_role_definition_id_fail" {
  command = plan

  variables {
    role_definitions = {
      "one" = {
        name               = "example-one"
        scope              = "/subscriptions/00000000-0000-0000-0000-000000000000"
        role_definition_id = "00000000-0000-0000-0000-000000000001"
        permissions        = [{ actions = ["*"] }]
      }
      "two" = {
        name               = "example-two"
        scope              = "/subscriptions/00000000-0000-0000-0000-000000000000"
        role_definition_id = "00000000-0000-0000-0000-000000000001"
        permissions        = [{ actions = ["*"] }]
      }
    }
  }

  expect_failures = [var.role_definitions]
}

run "assignable_root_fail" {
  command = plan

  variables {
    role_definitions = {
      "bad" = {
        name              = "example-role"
        scope             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        assignable_scopes = ["/"]
        permissions       = [{ actions = ["*"] }]
      }
    }
  }

  expect_failures = [var.role_definitions]
}

run "assignable_wildcard_fail" {
  command = plan

  variables {
    role_definitions = {
      "bad" = {
        name              = "example-role"
        scope             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        assignable_scopes = ["/subscriptions/*"]
        permissions       = [{ actions = ["*"] }]
      }
    }
  }

  expect_failures = [var.role_definitions]
}

run "assignable_prefix_fail" {
  command = plan

  variables {
    role_definitions = {
      "bad" = {
        name              = "example-role"
        scope             = "/subscriptions/00000000-0000-0000-0000-000000000000"
        assignable_scopes = ["/foo/bar"]
        permissions       = [{ actions = ["*"] }]
      }
    }
  }

  expect_failures = [var.role_definitions]
}

run "assignable_two_management_groups_fail" {
  command = plan

  variables {
    role_definitions = {
      "bad" = {
        name  = "example-role"
        scope = "/providers/Microsoft.Management/managementGroups/example-platform"
        assignable_scopes = [
          "/providers/Microsoft.Management/managementGroups/example-platform",
          "/providers/Microsoft.Management/managementGroups/example-workload",
        ]
        permissions = [{ actions = ["*"] }]
      }
    }
  }

  expect_failures = [var.role_definitions]
}

run "assignable_too_many_fail" {
  command = plan

  variables {
    role_definitions = {
      "bad" = {
        name  = "example-role"
        scope = "/subscriptions/00000000-0000-0000-0000-000000000000"
        assignable_scopes = concat(
          [for i in range(1001) : "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/example-a${i}"],
          [for i in range(1000) : "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/example-b${i}"],
        )
        permissions = [{ actions = ["*"] }]
      }
    }
  }

  expect_failures = [var.role_definitions]
}

run "permissions_empty_fail" {
  command = plan

  variables {
    role_definitions = {
      "bad" = {
        name        = "example-role"
        scope       = "/subscriptions/00000000-0000-0000-0000-000000000000"
        permissions = []
      }
    }
  }

  expect_failures = [var.role_definitions]
}

run "only_not_actions_fail" {
  command = plan

  variables {
    role_definitions = {
      "bad" = {
        name  = "example-role"
        scope = "/subscriptions/00000000-0000-0000-0000-000000000000"
        permissions = [
          {
            not_actions = ["Microsoft.Compute/virtualMachines/read"]
          }
        ]
      }
    }
  }

  expect_failures = [var.role_definitions]
}

run "wildcard_action_fail" {
  command = plan

  variables {
    role_definitions = {
      "bad" = {
        name        = "example-role"
        scope       = "/subscriptions/00000000-0000-0000-0000-000000000000"
        permissions = [{ actions = ["*/*"] }]
      }
    }
  }

  expect_failures = [var.role_definitions]
}
