mock_provider "azurerm" {
  # azurerm 5.x parses referenced resource IDs at plan time — the mock's
  # synthetic IDs must be real ARM IDs.
  mock_resource "azurerm_management_group" {
    defaults = {
      id               = "/providers/Microsoft.Management/managementGroups/mock"
      tenant_scoped_id = "/tenants/00000000-0000-0000-0000-000000000000/providers/Microsoft.Management/managementGroups/mock"
    }
  }
  mock_resource "azurerm_management_group_subscription_association" {
    defaults = {
      id = "/providers/Microsoft.Management/managementGroups/mock/subscriptions/00000000-0000-0000-0000-000000000000"
    }
  }
}

run "empty" {
  command = plan

  variables {
    management_groups         = {}
    subscription_associations = {}
  }

  assert {
    condition     = length(output.management_group_ids) == 0
    error_message = "no groups means an empty output map"
  }

  assert {
    condition     = length(output.subscription_association_ids) == 0
    error_message = "no associations means an empty output map"
  }
}

run "tree_wiring" {
  command = plan

  variables {
    management_groups = {
      "root" = {
        name         = "example-root"
        display_name = "Example Root"
      }
      "platform" = {
        name                        = "example-platform"
        parent_management_group_key = "root"
      }
      "workload" = {
        name                        = "example-workload"
        parent_management_group_key = "platform"
      }
      "external-child" = {
        name                       = "example-external-child"
        parent_management_group_id = "/providers/Microsoft.Management/managementGroups/example-external"
      }
    }
  }

  assert {
    condition     = toset(keys(output.management_group_ids)) == toset(["external-child", "platform", "root", "workload"])
    error_message = "every group is keyed by its input key"
  }

  assert {
    condition     = length(azurerm_management_group.level_1) == 2
    error_message = "root and raw-parent groups land at level 1"
  }

  assert {
    condition     = length(azurerm_management_group.level_2) == 1
    error_message = "a child of a level-1 group lands at level 2"
  }

  assert {
    condition     = length(azurerm_management_group.level_3) == 1
    error_message = "a grandchild lands at level 3"
  }

  assert {
    condition     = output.management_group_ids["root"] == "/providers/Microsoft.Management/managementGroups/mock"
    error_message = "IDs are the azurerm_management_group resource IDs"
  }
}

run "generated_name" {
  command = plan

  variables {
    management_groups = {
      "generated" = {}
    }
  }

  assert {
    condition     = length(azurerm_management_group.level_1) == 1
    error_message = "an entry without name is accepted; Azure generates the UUID"
  }
}

run "name_charset_ok" {
  command = plan

  variables {
    management_groups = {
      "landing" = {
        name = "mg-landing_zones.(prod)-1"
      }
    }
  }

  assert {
    condition     = length(azurerm_management_group.level_1) == 1
    error_message = "letters, digits, -, _, (, ), . are accepted"
  }
}

run "six_levels_ok" {
  command = plan

  variables {
    management_groups = {
      "l1" = { name = "example-l1" }
      "l2" = { name = "example-l2", parent_management_group_key = "l1" }
      "l3" = { name = "example-l3", parent_management_group_key = "l2" }
      "l4" = { name = "example-l4", parent_management_group_key = "l3" }
      "l5" = { name = "example-l5", parent_management_group_key = "l4" }
      "l6" = { name = "example-l6", parent_management_group_key = "l5" }
    }
  }

  assert {
    condition     = length(azurerm_management_group.level_6) == 1
    error_message = "six levels fit in the module"
  }

  assert {
    condition     = length(output.management_group_ids) == 6
    error_message = "all six levels are exported"
  }
}

run "seven_levels_fail" {
  command = plan

  variables {
    management_groups = {
      "l1" = { name = "example-l1" }
      "l2" = { name = "example-l2", parent_management_group_key = "l1" }
      "l3" = { name = "example-l3", parent_management_group_key = "l2" }
      "l4" = { name = "example-l4", parent_management_group_key = "l3" }
      "l5" = { name = "example-l5", parent_management_group_key = "l4" }
      "l6" = { name = "example-l6", parent_management_group_key = "l5" }
      "l7" = { name = "example-l7", parent_management_group_key = "l6" }
    }
  }

  expect_failures = [output.management_group_ids]
}

run "cycle_fail" {
  command = plan

  variables {
    management_groups = {
      "a" = { name = "example-a", parent_management_group_key = "b" }
      "b" = { name = "example-b", parent_management_group_key = "a" }
    }
  }

  expect_failures = [output.management_group_ids]
}

run "name_empty_fail" {
  command = plan

  variables {
    management_groups = {
      "bad" = { name = "" }
    }
  }

  expect_failures = [var.management_groups]
}

run "name_too_long_fail" {
  command = plan

  variables {
    management_groups = {
      "bad" = { name = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa" }
    }
  }

  expect_failures = [var.management_groups]
}

run "duplicate_names_fail" {
  command = plan

  variables {
    management_groups = {
      "one" = { name = "example-group" }
      "two" = { name = "Example-Group" }
    }
  }

  expect_failures = [var.management_groups]
}

run "blank_display_name_fail" {
  command = plan

  variables {
    management_groups = {
      "bad" = { display_name = "   " }
    }
  }

  expect_failures = [var.management_groups]
}

run "parent_key_and_id_fail" {
  command = plan

  variables {
    management_groups = {
      "root" = {}
      "bad" = {
        parent_management_group_key = "root"
        parent_management_group_id  = "/providers/Microsoft.Management/managementGroups/example-external"
      }
    }
  }

  expect_failures = [var.management_groups]
}

run "dangling_parent_key_fail" {
  command = plan

  variables {
    management_groups = {
      "bad" = { parent_management_group_key = "missing" }
    }
  }

  expect_failures = [var.management_groups]
}

run "self_parent_fail" {
  command = plan

  variables {
    management_groups = {
      "self" = { parent_management_group_key = "self" }
    }
  }

  expect_failures = [var.management_groups]
}

run "bad_parent_id_fail" {
  command = plan

  variables {
    management_groups = {
      "bad" = { parent_management_group_id = "/subscriptions/00000000-0000-0000-0000-000000000000" }
    }
  }

  expect_failures = [var.management_groups]
}

run "parent_id_case_fail" {
  command = plan

  variables {
    management_groups = {
      "bad" = { parent_management_group_id = "/providers/microsoft.management/managementgroups/example-external" }
    }
  }

  expect_failures = [var.management_groups]
}

run "assoc_both_fail" {
  command = plan

  variables {
    management_groups = {
      "root" = {}
    }
    subscription_associations = {
      "bad" = {
        subscription_id      = "12345678-1234-5678-9012-123456789012"
        management_group_key = "root"
        management_group_id  = "/providers/Microsoft.Management/managementGroups/example-external"
      }
    }
  }

  expect_failures = [var.subscription_associations]
}

run "assoc_neither_fail" {
  command = plan

  variables {
    subscription_associations = {
      "bad" = {
        subscription_id = "12345678-1234-5678-9012-123456789012"
      }
    }
  }

  expect_failures = [var.subscription_associations]
}

run "assoc_dangling_key_fail" {
  command = plan

  variables {
    management_groups = {
      "root" = {}
    }
    subscription_associations = {
      "orphan" = {
        subscription_id      = "12345678-1234-5678-9012-123456789012"
        management_group_key = "missing"
      }
    }
  }

  expect_failures = [azurerm_management_group_subscription_association.association["orphan"]]
}

run "assoc_bad_guid_fail" {
  command = plan

  variables {
    management_groups = {
      "root" = {}
    }
    subscription_associations = {
      "bad" = {
        subscription_id      = "not-a-guid"
        management_group_key = "root"
      }
    }
  }

  expect_failures = [var.subscription_associations]
}

run "assoc_full_subscription_id_fail" {
  command = plan

  variables {
    management_groups = {
      "root" = {}
    }
    subscription_associations = {
      "bad" = {
        subscription_id      = "/subscriptions/00000000-0000-0000-0000-000000000000"
        management_group_key = "root"
      }
    }
  }

  expect_failures = [var.subscription_associations]
}

run "assoc_duplicate_subscription_fail" {
  command = plan

  variables {
    management_groups = {
      "one" = {}
      "two" = {}
    }
    subscription_associations = {
      "first" = {
        subscription_id      = "12345678-1234-5678-9012-123456789012"
        management_group_key = "one"
      }
      "second" = {
        subscription_id      = "12345678-1234-5678-9012-123456789012"
        management_group_key = "two"
      }
    }
  }

  expect_failures = [var.subscription_associations]
}

run "assoc_bad_group_id_fail" {
  command = plan

  variables {
    subscription_associations = {
      "bad" = {
        subscription_id     = "12345678-1234-5678-9012-123456789012"
        management_group_id = "example-external"
      }
    }
  }

  expect_failures = [var.subscription_associations]
}

run "associations_ok" {
  command = plan

  variables {
    management_groups = {
      "root" = {}
    }
    subscription_associations = {
      "by-key" = {
        subscription_id      = "ABCDEF12-3456-7890-ABCD-EF1234567890"
        management_group_key = "root"
      }
      "by-id" = {
        subscription_id     = "12345678-1234-5678-9012-123456789012"
        management_group_id = "/providers/microsoft.management/managementgroups/example-external"
      }
    }
  }

  assert {
    condition     = length(azurerm_management_group_subscription_association.association) == 2
    error_message = "key and raw-ID associations can be mixed"
  }

  assert {
    condition     = toset(keys(output.subscription_association_ids)) == toset(["by-id", "by-key"])
    error_message = "associations are keyed by input key"
  }
}
