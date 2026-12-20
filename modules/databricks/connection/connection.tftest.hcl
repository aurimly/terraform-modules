mock_provider "databricks" {}

run "empty_map" {
  command = plan

  assert {
    condition = (
      length(output.connection_ids) == 0 &&
      length(output.connection_full_names) == 0 &&
      length(output.connection_unique_ids) == 0 &&
      length(output.connection_urls) == 0
    )
    error_message = "an empty map must produce no outputs."
  }
}

run "options_environment_and_flags" {
  command = plan

  variables {
    connections = {
      "mysql" = {
        name            = "example_mysql"
        connection_type = "mysql"
        comment         = "managed by terraform"
        properties      = { purpose = "testing" }
        owner           = "account users"
        read_only       = true
        options = {
          host     = "example.mysql.database.azure.com"
          port     = "3306"
          user     = "example_user"
          password = "example-password"
        }
        environment_settings = {
          environment_version = "2"
          java_dependencies   = ["org.example:example:1.0"]
        }
      }
    }
  }

  assert {
    condition = (
      databricks_connection.this["mysql"].name == "example_mysql" &&
      databricks_connection.this["mysql"].connection_type == "MYSQL" &&
      databricks_connection.this["mysql"].comment == "managed by terraform" &&
      databricks_connection.this["mysql"].owner == "account users" &&
      databricks_connection.this["mysql"].read_only == true &&
      databricks_connection.this["mysql"].properties["purpose"] == "testing"
    )
    error_message = "scalar fields and canonicalized connection_type must reach the resource."
  }

  assert {
    condition = (
      length(databricks_connection.this["mysql"].environment_settings) == 1 &&
      databricks_connection.this["mysql"].environment_settings[0].environment_version == "2" &&
      length(databricks_connection.this["mysql"].environment_settings[0].java_dependencies) == 1 &&
      databricks_connection.this["mysql"].environment_settings[0].java_dependencies[0] == "org.example:example:1.0"
    )
    error_message = "environment_settings must populate its block values."
  }

  assert {
    condition     = length(output.connection_ids) == 1 && length(output.connection_full_names) == 1
    error_message = "expected one connection and its outputs."
  }
}

run "schema_level_same_name_different_parents" {
  command = plan

  variables {
    connections = {
      "raw" = {
        name            = "example"
        connection_type = "http"
        parent          = "schemas/analytics.raw"
        options         = { host = "https://example.com", port = "443" }
      }
      "curated" = {
        name            = "example"
        connection_type = "HTTP"
        parent          = "schemas/analytics.curated"
        options         = { host = "https://example.com", port = "443" }
      }
    }
  }

  assert {
    condition = (
      databricks_connection.this["raw"].parent == "schemas/analytics.raw" &&
      databricks_connection.this["curated"].parent == "schemas/analytics.curated" &&
      databricks_connection.this["raw"].connection_type == "HTTP" &&
      databricks_connection.this["curated"].connection_type == "HTTP"
    )
    error_message = "schema-level connections with the same name in different parent schemas must be accepted."
  }
}

run "write_only_options" {
  command = plan

  variables {
    connections = {
      "main" = {
        name               = "example_mysql"
        connection_type    = "MYSQL"
        options            = { host = "example.mysql.database.azure.com", port = "3306" }
        options_wo         = "{\"user\":\"example_user\",\"password\":\"example-password\"}"
        options_wo_version = 1
      }
    }
  }

  assert {
    condition = (
      databricks_connection.this["main"].options["host"] == "example.mysql.database.azure.com" &&
      databricks_connection.this["main"].options_wo_version == 1
    )
    error_message = "write-only options version and non-sensitive options must reach the resource."
  }

  assert {
    condition     = length(output.connection_ids) == 1
    error_message = "expected one write-only connection."
  }
}

run "rejects_blank_map_key" {
  command = plan

  variables {
    connections = {
      " " = { name = "example", connection_type = "HTTP", options = { host = "https://example.com" } }
    }
  }

  expect_failures = [var.connections]
}

run "rejects_blank_name" {
  command = plan

  variables {
    connections = {
      "main" = { name = " ", connection_type = "HTTP", options = { host = "https://example.com" } }
    }
  }

  expect_failures = [var.connections]
}

run "rejects_blank_connection_type" {
  command = plan

  variables {
    connections = {
      "main" = { name = "example", connection_type = " ", options = { host = "https://example.com" } }
    }
  }

  expect_failures = [var.connections]
}

run "rejects_blank_owner" {
  command = plan

  variables {
    connections = {
      "main" = { name = "example", connection_type = "HTTP", owner = " ", options = { host = "https://example.com" } }
    }
  }

  expect_failures = [var.connections]
}

run "rejects_parent_without_schemas_prefix" {
  command = plan

  variables {
    connections = {
      "main" = { name = "example", connection_type = "HTTP", parent = "analytics.raw", options = { host = "https://example.com" } }
    }
  }

  expect_failures = [var.connections]
}

run "rejects_parent_with_extra_segment" {
  command = plan

  variables {
    connections = {
      "main" = { name = "example", connection_type = "HTTP", parent = "schemas/analytics.raw.extra", options = { host = "https://example.com" } }
    }
  }

  expect_failures = [var.connections]
}

run "rejects_parent_with_blank_segment" {
  command = plan

  variables {
    connections = {
      "main" = { name = "example", connection_type = "HTTP", parent = "schemas/analytics.", options = { host = "https://example.com" } }
    }
  }

  expect_failures = [var.connections]
}

run "rejects_parent_with_uppercase_prefix" {
  command = plan

  variables {
    connections = {
      "main" = { name = "example", connection_type = "HTTP", parent = "Schemas/analytics.raw", options = { host = "https://example.com" } }
    }
  }

  expect_failures = [var.connections]
}

run "rejects_duplicate_metastore_level_names" {
  command = plan

  variables {
    connections = {
      "first"  = { name = "Example", connection_type = "HTTP", options = { host = "https://example.com" } }
      "second" = { name = "example", connection_type = "HTTP", options = { host = "https://example.com" } }
    }
  }

  expect_failures = [var.connections]
}

run "rejects_duplicate_schema_level_names" {
  command = plan

  variables {
    connections = {
      "first"  = { name = "Example", connection_type = "HTTP", parent = "schemas/analytics.raw", options = { host = "https://example.com" } }
      "second" = { name = "example", connection_type = "HTTP", parent = "schemas/Analytics.Raw", options = { host = "https://example.com" } }
    }
  }

  expect_failures = [var.connections]
}

run "rejects_blank_property_key" {
  command = plan

  variables {
    connections = {
      "main" = {
        name            = "example"
        connection_type = "HTTP"
        options         = { host = "https://example.com" }
        properties      = { " " = "value" }
      }
    }
  }

  expect_failures = [var.connections]
}

run "rejects_blank_option_key" {
  command = plan

  variables {
    connections = {
      "main" = {
        name            = "example"
        connection_type = "HTTP"
        options         = { " " = "value" }
      }
    }
  }

  expect_failures = [var.connections]
}

run "rejects_blank_environment_version" {
  command = plan

  variables {
    connections = {
      "main" = {
        name                 = "example"
        connection_type      = "HTTP"
        options              = { host = "https://example.com" }
        environment_settings = { environment_version = " " }
      }
    }
  }

  expect_failures = [var.connections]
}

run "rejects_blank_java_dependency" {
  command = plan

  variables {
    connections = {
      "main" = {
        name                 = "example"
        connection_type      = "HTTP"
        options              = { host = "https://example.com" }
        environment_settings = { java_dependencies = ["org.example:example:1.0", " "] }
      }
    }
  }

  expect_failures = [var.connections]
}

run "rejects_missing_options" {
  command = plan

  variables {
    connections = {
      "main" = { name = "example", connection_type = "HTTP" }
    }
  }

  expect_failures = [var.connections]
}

run "rejects_empty_options_without_write_only" {
  command = plan

  variables {
    connections = {
      "main" = { name = "example", connection_type = "HTTP", options = {} }
    }
  }

  expect_failures = [var.connections]
}

run "rejects_options_wo_without_version" {
  command = plan

  variables {
    connections = {
      "main" = {
        name            = "example"
        connection_type = "MYSQL"
        options         = { host = "example.com" }
        options_wo      = "{\"password\":\"example-password\"}"
      }
    }
  }

  expect_failures = [var.connections]
}

run "rejects_version_without_options_wo" {
  command = plan

  variables {
    connections = {
      "main" = {
        name               = "example"
        connection_type    = "MYSQL"
        options            = { host = "example.com" }
        options_wo_version = 1
      }
    }
  }

  expect_failures = [var.connections]
}

run "rejects_options_wo_version_zero" {
  command = plan

  variables {
    connections = {
      "main" = {
        name               = "example"
        connection_type    = "MYSQL"
        options            = { host = "example.com" }
        options_wo         = "{\"password\":\"example-password\"}"
        options_wo_version = 0
      }
    }
  }

  expect_failures = [var.connections]
}

run "rejects_options_wo_version_fractional" {
  command = plan

  variables {
    connections = {
      "main" = {
        name               = "example"
        connection_type    = "MYSQL"
        options            = { host = "example.com" }
        options_wo         = "{\"password\":\"example-password\"}"
        options_wo_version = 1.5
      }
    }
  }

  expect_failures = [var.connections]
}

run "rejects_options_wo_invalid_json" {
  command = plan

  variables {
    connections = {
      "main" = {
        name               = "example"
        connection_type    = "MYSQL"
        options            = { host = "example.com" }
        options_wo         = "not-json"
        options_wo_version = 1
      }
    }
  }

  expect_failures = [var.connections]
}

run "rejects_options_wo_json_array" {
  command = plan

  variables {
    connections = {
      "main" = {
        name               = "example"
        connection_type    = "MYSQL"
        options            = { host = "example.com" }
        options_wo         = "[\"password\"]"
        options_wo_version = 1
      }
    }
  }

  expect_failures = [var.connections]
}

run "rejects_options_wo_empty_object" {
  command = plan

  variables {
    connections = {
      "main" = {
        name               = "example"
        connection_type    = "MYSQL"
        options            = { host = "example.com" }
        options_wo         = "{}"
        options_wo_version = 1
      }
    }
  }

  expect_failures = [var.connections]
}

run "rejects_options_wo_non_string_value" {
  command = plan

  variables {
    connections = {
      "main" = {
        name               = "example"
        connection_type    = "MYSQL"
        options            = { host = "example.com" }
        options_wo         = "{\"password\":1}"
        options_wo_version = 1
      }
    }
  }

  expect_failures = [var.connections]
}

run "rejects_options_wo_blank_key" {
  command = plan

  variables {
    connections = {
      "main" = {
        name               = "example"
        connection_type    = "MYSQL"
        options            = { host = "example.com" }
        options_wo         = "{\" \":\"example-password\"}"
        options_wo_version = 1
      }
    }
  }

  expect_failures = [var.connections]
}

run "rejects_options_wo_blank_value" {
  command = plan

  variables {
    connections = {
      "main" = {
        name               = "example"
        connection_type    = "MYSQL"
        options            = { host = "example.com" }
        options_wo         = "{\"password\":\" \"}"
        options_wo_version = 1
      }
    }
  }

  expect_failures = [var.connections]
}

run "rejects_options_wo_key_overlap" {
  command = plan

  variables {
    connections = {
      "main" = {
        name               = "example"
        connection_type    = "MYSQL"
        options            = { host = "example.com", password = "example-password" }
        options_wo         = "{\"password\":\"other-password\"}"
        options_wo_version = 1
      }
    }
  }

  expect_failures = [var.connections]
}
