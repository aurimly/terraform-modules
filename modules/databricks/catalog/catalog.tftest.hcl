mock_provider "databricks" {}

run "minimal_catalog" {
  command = plan

  variables {
    catalogs = {
      "analytics" = {
        name    = "analytics"
        comment = "managed by terraform"
      }
    }
  }

  assert {
    condition     = length(keys(output.catalog_ids)) == 1 && length(keys(output.catalog_metastore_ids)) == 1
    error_message = "expected one catalog and its metastore ID."
  }

  assert {
    condition     = length(keys(output.schema_ids)) == 0
    error_message = "a catalog without schemas must produce no schema outputs."
  }
}

run "catalog_with_nested_schemas" {
  command = plan

  variables {
    catalogs = {
      "analytics" = {
        name           = "analytics"
        isolation_mode = "isolated"
        properties     = { purpose = "testing" }
        schemas = {
          "raw" = { name = "raw", comment = "landing" }
          "curated" = {
            name                           = "curated"
            enable_predictive_optimization = "enable"
          }
        }
      }
    }
  }

  assert {
    condition     = length(keys(output.schema_ids)) == 2
    error_message = "expected two schema output keys."
  }

  assert {
    condition     = databricks_schema.this["analytics/raw"].name == "raw" && databricks_schema.this["analytics/raw"].catalog_name == "analytics" && databricks_schema.this["analytics/curated"].name == "curated"
    error_message = "nested schemas must wire their own catalog and names."
  }
}

run "rejects_blank_catalog_key" {
  command = plan

  variables {
    catalogs = {
      " " = { name = "analytics" }
    }
  }

  expect_failures = [var.catalogs]
}

run "rejects_slash_catalog_key" {
  command = plan

  variables {
    catalogs = {
      "a/b" = { name = "analytics" }
    }
  }

  expect_failures = [var.catalogs]
}

run "rejects_blank_schema_key" {
  command = plan

  variables {
    catalogs = {
      "analytics" = {
        name    = "analytics"
        schemas = { " " = { name = "raw" } }
      }
    }
  }

  expect_failures = [var.catalogs]
}

run "rejects_slash_schema_key" {
  command = plan

  variables {
    catalogs = {
      "analytics" = {
        name    = "analytics"
        schemas = { "a/b" = { name = "raw" } }
      }
    }
  }

  expect_failures = [var.catalogs]
}

run "rejects_blank_catalog_name" {
  command = plan

  variables {
    catalogs = {
      "analytics" = { name = " " }
    }
  }

  expect_failures = [var.catalogs]
}

run "rejects_duplicate_catalog_names" {
  command = plan

  variables {
    catalogs = {
      "one" = { name = "Analytics" }
      "two" = { name = "analytics" }
    }
  }

  expect_failures = [var.catalogs]
}

run "rejects_blank_schema_name" {
  command = plan

  variables {
    catalogs = {
      "analytics" = {
        name    = "analytics"
        schemas = { "raw" = { name = " " } }
      }
    }
  }

  expect_failures = [var.catalogs]
}

run "rejects_duplicate_schema_names" {
  command = plan

  variables {
    catalogs = {
      "analytics" = {
        name = "analytics"
        schemas = {
          "raw-one" = { name = "Raw" }
          "raw-two" = { name = "raw" }
        }
      }
    }
  }

  expect_failures = [var.catalogs]
}

run "rejects_invalid_isolation_mode" {
  command = plan

  variables {
    catalogs = {
      "analytics" = { name = "analytics", isolation_mode = "PRIVATE" }
    }
  }

  expect_failures = [var.catalogs]
}

run "rejects_invalid_catalog_predictive_optimization" {
  command = plan

  variables {
    catalogs = {
      "analytics" = { name = "analytics", enable_predictive_optimization = "ON" }
    }
  }

  expect_failures = [var.catalogs]
}

run "rejects_invalid_schema_predictive_optimization" {
  command = plan

  variables {
    catalogs = {
      "analytics" = {
        name    = "analytics"
        schemas = { "raw" = { name = "raw", enable_predictive_optimization = "ON" } }
      }
    }
  }

  expect_failures = [var.catalogs]
}

run "rejects_blank_catalog_storage_root" {
  command = plan

  variables {
    catalogs = {
      "analytics" = { name = "analytics", storage_root = " " }
    }
  }

  expect_failures = [var.catalogs]
}

run "rejects_blank_schema_storage_root" {
  command = plan

  variables {
    catalogs = {
      "analytics" = {
        name    = "analytics"
        schemas = { "raw" = { name = "raw", storage_root = " " } }
      }
    }
  }

  expect_failures = [var.catalogs]
}

run "rejects_blank_owner" {
  command = plan

  variables {
    catalogs = {
      "analytics" = { name = "analytics", owner = " " }
    }
  }

  expect_failures = [var.catalogs]
}

run "empty_inputs" {
  command = plan

  variables {
    catalogs = {}
  }

  assert {
    condition     = length(keys(output.catalog_ids)) == 0 && length(keys(output.schema_ids)) == 0
    error_message = "empty inputs must plan no resources and empty outputs."
  }
}

run "omitted_inputs" {
  command = plan

  assert {
    condition     = length(keys(output.catalog_ids)) == 0 && length(keys(output.schema_ids)) == 0
    error_message = "omitted inputs must plan no resources and empty outputs."
  }
}
