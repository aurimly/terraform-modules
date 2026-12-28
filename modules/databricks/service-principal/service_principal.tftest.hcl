mock_provider "databricks" {}

run "empty_map" {
  command = plan

  assert {
    condition     = length(output.service_principal_ids) == 0 && length(output.application_ids) == 0
    error_message = "an empty map must produce no outputs."
  }
}

run "valid_service_principals" {
  command = plan

  variables {
    service_principals = {
      "name-only" = {
        display_name = "Example Name Only"
        active       = true
      }
      "app-only" = {
        application_id           = "11111111-1111-1111-1111-111111111111"
        active                   = false
        disable_as_user_deletion = true
      }
      "both-delete" = {
        display_name             = "Example Both"
        application_id           = "22222222-2222-2222-2222-222222222222"
        external_id              = "example-ext-2"
        active                   = true
        disable_as_user_deletion = false
      }
    }
  }

  assert {
    condition     = length(output.service_principal_ids) == 3 && length(output.application_ids) == 3
    error_message = "expected three service principal id and application id outputs."
  }

  assert {
    condition = (
      databricks_service_principal.this["name-only"].api == "account" &&
      databricks_service_principal.this["name-only"].active == true &&
      databricks_service_principal.this["name-only"].disable_as_user_deletion == true
    )
    error_message = "name-only service principal must use the account api, active=true and default deletion flag true."
  }

  assert {
    condition = (
      databricks_service_principal.this["app-only"].active == false &&
      databricks_service_principal.this["app-only"].disable_as_user_deletion == true &&
      databricks_service_principal.this["app-only"].application_id == "11111111-1111-1111-1111-111111111111"
    )
    error_message = "app-only service principal must preserve active=false, deletion flag and application_id."
  }

  assert {
    condition = (
      databricks_service_principal.this["both-delete"].api == "account" &&
      databricks_service_principal.this["both-delete"].active == true &&
      databricks_service_principal.this["both-delete"].disable_as_user_deletion == false
    )
    error_message = "explicit disable_as_user_deletion=false must be forwarded with account api."
  }
}

run "rejects_blank_top_key" {
  command = plan

  variables {
    service_principals = {
      " " = {
        display_name = "Blank Key"
        active       = true
      }
    }
  }

  expect_failures = [var.service_principals]
}

run "rejects_null_top_map" {
  command = plan

  variables {
    service_principals = null
  }

  expect_failures = [var.service_principals]
}

run "rejects_null_entry" {
  command = plan

  variables {
    service_principals = {
      "main" = null
    }
  }

  expect_failures = [var.service_principals]
}

run "rejects_null_active" {
  command = plan

  variables {
    service_principals = {
      "main" = {
        display_name = "Null Active"
        active       = null
      }
    }
  }

  expect_failures = [var.service_principals]
}

run "rejects_blank_display_name" {
  command = plan

  variables {
    service_principals = {
      "main" = {
        display_name = " "
        active       = true
      }
    }
  }

  expect_failures = [var.service_principals]
}

run "rejects_blank_application_id" {
  command = plan

  variables {
    service_principals = {
      "main" = {
        application_id = " "
        active         = true
      }
    }
  }

  expect_failures = [var.service_principals]
}

run "rejects_blank_external_id" {
  command = plan

  variables {
    service_principals = {
      "main" = {
        display_name = "Example SP"
        external_id  = " "
        active       = true
      }
    }
  }

  expect_failures = [var.service_principals]
}

run "rejects_missing_both_selectors" {
  command = plan

  variables {
    service_principals = {
      "main" = {
        active = true
      }
    }
  }

  expect_failures = [var.service_principals]
}

run "rejects_duplicate_casefold_application_id" {
  command = plan

  variables {
    service_principals = {
      "first" = {
        application_id = "AAAAAAAA-1111-1111-1111-111111111111"
        active         = true
      }
      "second" = {
        application_id = "aaaaaaaa-1111-1111-1111-111111111111"
        active         = true
      }
    }
  }

  expect_failures = [var.service_principals]
}
