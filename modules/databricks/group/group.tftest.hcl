mock_provider "databricks" {}

run "empty_map" {
  command = plan

  assert {
    condition     = length(output.group_ids) == 0 && length(output.group_names) == 0
    error_message = "an empty map must produce no outputs."
  }
}

run "valid_groups" {
  command = plan

  variables {
    groups = {
      "analysts" = {
        display_name = "Example Analysts"
      }
      "engineers" = {
        display_name = "Example Engineers"
        external_id  = "example-external-group"
      }
    }
  }

  assert {
    condition     = length(output.group_ids) == 2 && length(output.group_names) == 2
    error_message = "expected two group outputs."
  }

  assert {
    condition = (
      databricks_group.this["analysts"].api == "account" &&
      databricks_group.this["analysts"].display_name == "Example Analysts" &&
      databricks_group.this["engineers"].api == "account" &&
      databricks_group.this["engineers"].display_name == "Example Engineers" &&
      databricks_group.this["engineers"].external_id == "example-external-group"
    )
    error_message = "groups must use the account api and pass display_name and external_id."
  }
}

run "rejects_blank_top_key" {
  command = plan

  variables {
    groups = {
      " " = {
        display_name = "Blank Key Group"
      }
    }
  }

  expect_failures = [var.groups]
}

run "rejects_null_top_map" {
  command = plan

  variables {
    groups = null
  }

  expect_failures = [var.groups]
}

run "rejects_null_entry" {
  command = plan

  variables {
    groups = {
      "main" = null
    }
  }

  expect_failures = [var.groups]
}

run "rejects_blank_display_name" {
  command = plan

  variables {
    groups = {
      "main" = {
        display_name = " "
      }
    }
  }

  expect_failures = [var.groups]
}

run "rejects_reserved_users_name" {
  command = plan

  variables {
    groups = {
      "main" = {
        display_name = " Users "
      }
    }
  }

  expect_failures = [var.groups]
}

run "rejects_reserved_admins_name" {
  command = plan

  variables {
    groups = {
      "main" = {
        display_name = "ADMINS"
      }
    }
  }

  expect_failures = [var.groups]
}

run "rejects_blank_external_id" {
  command = plan

  variables {
    groups = {
      "main" = {
        display_name = "Example Group"
        external_id  = " "
      }
    }
  }

  expect_failures = [var.groups]
}

run "rejects_duplicate_casefold_display_name" {
  command = plan

  variables {
    groups = {
      "first" = {
        display_name = "Example Group"
      }
      "second" = {
        display_name = "example group"
      }
    }
  }

  expect_failures = [var.groups]
}
