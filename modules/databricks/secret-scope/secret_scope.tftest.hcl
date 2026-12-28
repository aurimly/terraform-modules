mock_provider "databricks" {}

run "empty_map" {
  command = plan

  assert {
    condition = (
      length(output.scope_ids) == 0 && length(output.scope_names) == 0 &&
      length(output.acl_ids) == 0 && length(output.secret_ids) == 0 &&
      length(output.secret_config_references) == 0
    )
    error_message = "an empty map must produce no outputs."
  }
}

run "valid_scopes" {
  command = plan

  variables {
    secret_scopes = {
      "app" = {
        name = "example-app"
        acls = {
          "readers" = {
            principal  = "example-readers"
            permission = "read"
          }
          "writers" = {
            principal  = "example-writers"
            permission = "Write"
          }
          "managers" = {
            principal  = "11111111-2222-3333-4444-555555555555"
            permission = "MANAGE"
          }
        }
        secrets = {
          "api" = {
            key                     = "api_token"
            string_value_wo_version = 1
          }
        }
      }
      "analytics" = {
        name = "Example-Analytics"
        secrets = {
          "daily" = {
            key                     = "daily_key"
            string_value_wo_version = 2
          }
        }
      }
    }
    secret_values = {
      "app/api"         = "   "
      "analytics/daily" = "example-value"
    }
  }

  assert {
    condition = (
      length(output.scope_ids) == 2 && length(output.scope_names) == 2 &&
      length(output.acl_ids) == 3 && length(output.secret_ids) == 2 &&
      length(output.secret_config_references) == 2
    )
    error_message = "expected two scopes, three ACLs and two secrets."
  }

  assert {
    condition = (
      toset(keys(output.acl_ids)) == toset(["app/readers", "app/writers", "app/managers"]) &&
      toset(keys(output.secret_ids)) == toset(["app/api", "analytics/daily"]) &&
      toset(keys(output.scope_ids)) == toset(["app", "analytics"])
    )
    error_message = "outputs must use the caller scope keys and flattened scope/child keys."
  }

  assert {
    condition = (
      databricks_secret_scope.this["app"].name == "example-app" &&
      databricks_secret_acl.this["app/readers"].permission == "READ" &&
      databricks_secret_acl.this["app/writers"].permission == "WRITE" &&
      databricks_secret_acl.this["app/managers"].permission == "MANAGE" &&
      databricks_secret_acl.this["app/readers"].scope == "example-app" &&
      databricks_secret_acl.this["app/readers"].principal == "example-readers"
    )
    error_message = "scope names and normalized ACL permissions and principals must be wired."
  }

  assert {
    condition = (
      databricks_secret.this["app/api"].scope == "example-app" &&
      databricks_secret.this["app/api"].key == "api_token" &&
      databricks_secret.this["app/api"].string_value_wo_version == 1 &&
      databricks_secret.this["analytics/daily"].string_value_wo_version == 2
    )
    error_message = "secret scope, key and write-only version must be wired; whitespace-only values are accepted."
  }
}

run "rejects_blank_top_key" {
  command = plan

  variables {
    secret_scopes = {
      " " = {
        name = "example-scope"
      }
    }
  }

  expect_failures = [var.secret_scopes]
}

run "rejects_null_top_map" {
  command = plan

  variables {
    secret_scopes = null
  }

  expect_failures = [var.secret_scopes]
}

run "rejects_null_scope_entry" {
  command = plan

  variables {
    secret_scopes = {
      "main" = null
    }
  }

  expect_failures = [var.secret_scopes]
}

run "rejects_invalid_scope_name" {
  command = plan

  variables {
    secret_scopes = {
      "main" = {
        name = "bad@name"
      }
    }
  }

  expect_failures = [var.secret_scopes]
}

run "rejects_too_long_scope_name" {
  command = plan

  variables {
    secret_scopes = {
      "main" = {
        name = join("", [for i in range(129) : "a"])
      }
    }
  }

  expect_failures = [var.secret_scopes]
}

run "rejects_duplicate_casefold_scope_name" {
  command = plan

  variables {
    secret_scopes = {
      "first" = {
        name = "Example-Scope"
      }
      "second" = {
        name = "example-scope"
      }
    }
  }

  expect_failures = [var.secret_scopes]
}

run "rejects_slash_scope_map_key" {
  command = plan

  variables {
    secret_scopes = {
      "a/b" = {
        name = "example-scope"
      }
    }
  }

  expect_failures = [var.secret_scopes]
}

run "rejects_blank_acl_child_key" {
  command = plan

  variables {
    secret_scopes = {
      "main" = {
        name = "example-scope"
        acls = {
          " " = {
            principal  = "example-principal"
            permission = "READ"
          }
        }
      }
    }
  }

  expect_failures = [var.secret_scopes]
}

run "rejects_slash_acl_child_key" {
  command = plan

  variables {
    secret_scopes = {
      "main" = {
        name = "example-scope"
        acls = {
          "a/b" = {
            principal  = "example-principal"
            permission = "READ"
          }
        }
      }
    }
  }

  expect_failures = [var.secret_scopes]
}

run "rejects_null_acl_entry" {
  command = plan

  variables {
    secret_scopes = {
      "main" = {
        name = "example-scope"
        acls = {
          "entry" = null
        }
      }
    }
  }

  expect_failures = [var.secret_scopes]
}

run "rejects_blank_acl_principal" {
  command = plan

  variables {
    secret_scopes = {
      "main" = {
        name = "example-scope"
        acls = {
          "entry" = {
            principal  = " "
            permission = "READ"
          }
        }
      }
    }
  }

  expect_failures = [var.secret_scopes]
}

run "rejects_invalid_acl_permission" {
  command = plan

  variables {
    secret_scopes = {
      "main" = {
        name = "example-scope"
        acls = {
          "entry" = {
            principal  = "example-principal"
            permission = "ADMIN"
          }
        }
      }
    }
  }

  expect_failures = [var.secret_scopes]
}

run "rejects_duplicate_casefold_acl_principal" {
  command = plan

  variables {
    secret_scopes = {
      "main" = {
        name = "example-scope"
        acls = {
          "first" = {
            principal  = "Example-User"
            permission = "READ"
          }
          "second" = {
            principal  = " example-user "
            permission = "WRITE"
          }
        }
      }
    }
  }

  expect_failures = [var.secret_scopes]
}

run "rejects_blank_secret_child_key" {
  command = plan

  variables {
    secret_scopes = {
      "main" = {
        name = "example-scope"
        secrets = {
          " " = {
            key                     = "api_token"
            string_value_wo_version = 1
          }
        }
      }
    }
    secret_values = {
      "main/ " = "example-value"
    }
  }

  expect_failures = [var.secret_scopes]
}

run "rejects_slash_secret_child_key" {
  command = plan

  variables {
    secret_scopes = {
      "main" = {
        name = "example-scope"
        secrets = {
          "a/b" = {
            key                     = "api_token"
            string_value_wo_version = 1
          }
        }
      }
    }
    secret_values = {
      "main/a/b" = "example-value"
    }
  }

  expect_failures = [var.secret_scopes]
}

run "rejects_null_secret_entry" {
  command = plan

  variables {
    secret_scopes = {
      "main" = {
        name = "example-scope"
        secrets = {
          "child" = null
        }
      }
    }
    secret_values = {
      "main/child" = "example-value"
    }
  }

  expect_failures = [var.secret_scopes]
}

run "rejects_invalid_secret_key" {
  command = plan

  variables {
    secret_scopes = {
      "main" = {
        name = "example-scope"
        secrets = {
          "child" = {
            key                     = "bad@key"
            string_value_wo_version = 1
          }
        }
      }
    }
    secret_values = {
      "main/child" = "example-value"
    }
  }

  expect_failures = [var.secret_scopes]
}

run "rejects_too_long_secret_key" {
  command = plan

  variables {
    secret_scopes = {
      "main" = {
        name = "example-scope"
        secrets = {
          "child" = {
            key                     = join("", [for i in range(129) : "a"])
            string_value_wo_version = 1
          }
        }
      }
    }
    secret_values = {
      "main/child" = "example-value"
    }
  }

  expect_failures = [var.secret_scopes]
}

run "rejects_duplicate_casefold_secret_key" {
  command = plan

  variables {
    secret_scopes = {
      "main" = {
        name = "example-scope"
        secrets = {
          "first" = {
            key                     = "api_token"
            string_value_wo_version = 1
          }
          "second" = {
            key                     = "API_TOKEN"
            string_value_wo_version = 1
          }
        }
      }
    }
    secret_values = {
      "main/first"  = "example-value"
      "main/second" = "example-value"
    }
  }

  expect_failures = [var.secret_scopes]
}

run "rejects_null_secret_version" {
  command = plan

  variables {
    secret_scopes = {
      "main" = {
        name = "example-scope"
        secrets = {
          "child" = {
            key                     = "api_token"
            string_value_wo_version = null
          }
        }
      }
    }
    secret_values = {
      "main/child" = "example-value"
    }
  }

  expect_failures = [var.secret_scopes]
}

run "rejects_zero_secret_version" {
  command = plan

  variables {
    secret_scopes = {
      "main" = {
        name = "example-scope"
        secrets = {
          "child" = {
            key                     = "api_token"
            string_value_wo_version = 0
          }
        }
      }
    }
    secret_values = {
      "main/child" = "example-value"
    }
  }

  expect_failures = [var.secret_scopes]
}

run "rejects_negative_secret_version" {
  command = plan

  variables {
    secret_scopes = {
      "main" = {
        name = "example-scope"
        secrets = {
          "child" = {
            key                     = "api_token"
            string_value_wo_version = -1
          }
        }
      }
    }
    secret_values = {
      "main/child" = "example-value"
    }
  }

  expect_failures = [var.secret_scopes]
}

run "rejects_fractional_secret_version" {
  command = plan

  variables {
    secret_scopes = {
      "main" = {
        name = "example-scope"
        secrets = {
          "child" = {
            key                     = "api_token"
            string_value_wo_version = 1.5
          }
        }
      }
    }
    secret_values = {
      "main/child" = "example-value"
    }
  }

  expect_failures = [var.secret_scopes]
}

run "rejects_missing_secret_value" {
  command = plan

  variables {
    secret_scopes = {
      "main" = {
        name = "example-scope"
        secrets = {
          "child" = {
            key                     = "api_token"
            string_value_wo_version = 1
          }
        }
      }
    }
    secret_values = {}
  }

  expect_failures = [var.secret_values]
}

run "rejects_extra_secret_value" {
  command = plan

  variables {
    secret_values = {
      "extra/key" = "example-value"
    }
  }

  expect_failures = [var.secret_values]
}

run "rejects_substituted_secret_value_key" {
  command = plan

  variables {
    secret_scopes = {
      "main" = {
        name = "example-scope"
        secrets = {
          "child" = {
            key                     = "api_token"
            string_value_wo_version = 1
          }
        }
      }
    }
    secret_values = {
      "main/other" = "example-value"
    }
  }

  expect_failures = [var.secret_values]
}

run "rejects_empty_secret_value" {
  command = plan

  variables {
    secret_scopes = {
      "main" = {
        name = "example-scope"
        secrets = {
          "child" = {
            key                     = "api_token"
            string_value_wo_version = 1
          }
        }
      }
    }
    secret_values = {
      "main/child" = ""
    }
  }

  expect_failures = [var.secret_values]
}

run "rejects_null_secret_value" {
  command = plan

  variables {
    secret_scopes = {
      "main" = {
        name = "example-scope"
        secrets = {
          "child" = {
            key                     = "api_token"
            string_value_wo_version = 1
          }
        }
      }
    }
    secret_values = {
      "main/child" = null
    }
  }

  expect_failures = [var.secret_values]
}

run "rejects_null_secret_values_map" {
  command = plan

  variables {
    secret_scopes = {}
    secret_values = null
  }

  expect_failures = [var.secret_values]
}
