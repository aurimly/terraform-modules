mock_provider "databricks" {}

run "empty_map" {
  command = plan

  assert {
    condition     = length(output.user_ids) == 0 && length(output.user_names) == 0
    error_message = "an empty map must produce no outputs."
  }
}

run "valid_users" {
  command = plan

  variables {
    users = {
      "primary" = {
        user_name    = "primary@example.com"
        display_name = "Primary User"
        external_id  = "example-ext-1"
        active       = true
      }
      "deactivated" = {
        user_name                = "deactivated@example.com"
        active                   = false
        disable_as_user_deletion = true
      }
      "delete-on-remove" = {
        user_name                = "delete@example.com"
        active                   = true
        disable_as_user_deletion = false
      }
    }
  }

  assert {
    condition     = length(output.user_ids) == 3 && length(output.user_names) == 3
    error_message = "expected three user id and name outputs."
  }

  assert {
    condition = (
      databricks_user.this["primary"].api == "account" &&
      databricks_user.this["primary"].active == true &&
      databricks_user.this["primary"].disable_as_user_deletion == true &&
      databricks_user.this["primary"].user_name == "primary@example.com"
    )
    error_message = "active user must use the account api, default to deactivation on delete, and pass user_name."
  }

  assert {
    condition = (
      databricks_user.this["deactivated"].api == "account" &&
      databricks_user.this["deactivated"].active == false &&
      databricks_user.this["deactivated"].disable_as_user_deletion == true
    )
    error_message = "deactivated user must preserve active=false and true deletion flag."
  }

  assert {
    condition = (
      databricks_user.this["delete-on-remove"].disable_as_user_deletion == false &&
      databricks_user.this["delete-on-remove"].active == true
    )
    error_message = "explicit disable_as_user_deletion=false must be forwarded."
  }

  assert {
    condition     = output.user_names["primary"] == "primary@example.com" && output.user_names["deactivated"] == "deactivated@example.com"
    error_message = "user_names must map keys to configured usernames."
  }
}

run "rejects_blank_top_key" {
  command = plan

  variables {
    users = {
      " " = {
        user_name = "blank-key@example.com"
        active    = true
      }
    }
  }

  expect_failures = [var.users]
}

run "rejects_null_top_map" {
  command = plan

  variables {
    users = null
  }

  expect_failures = [var.users]
}

run "rejects_null_entry" {
  command = plan

  variables {
    users = {
      "main" = null
    }
  }

  expect_failures = [var.users]
}

run "rejects_null_active" {
  command = plan

  variables {
    users = {
      "main" = {
        user_name = "null-active@example.com"
        active    = null
      }
    }
  }

  expect_failures = [var.users]
}

run "rejects_blank_display_name" {
  command = plan

  variables {
    users = {
      "main" = {
        user_name    = "display@example.com"
        display_name = " "
        active       = true
      }
    }
  }

  expect_failures = [var.users]
}

run "rejects_blank_external_id" {
  command = plan

  variables {
    users = {
      "main" = {
        user_name   = "external@example.com"
        external_id = " "
        active      = true
      }
    }
  }

  expect_failures = [var.users]
}

run "rejects_blank_username" {
  command = plan

  variables {
    users = {
      "main" = {
        user_name = " "
        active    = true
      }
    }
  }

  expect_failures = [var.users]
}

run "rejects_duplicate_casefold_username" {
  command = plan

  variables {
    users = {
      "first" = {
        user_name = "same@example.com"
        active    = true
      }
      "second" = {
        user_name = "SAME@example.com"
        active    = true
      }
    }
  }

  expect_failures = [var.users]
}
