mock_provider "databricks" {}

run "empty_map" {
  command = plan

  assert {
    condition     = length(output.volume_ids) == 0 && length(output.volume_paths) == 0
    error_message = "an empty map must produce no outputs."
  }
}

run "managed_and_external_volumes" {
  command = plan

  variables {
    volumes = {
      "managed" = {
        name         = "example-managed"
        catalog_name = "analytics"
        schema_name  = "raw"
        volume_type  = "managed"
        owner        = "account users"
        comment      = "managed by terraform"
      }
      "external" = {
        name             = "example-external"
        catalog_name     = "analytics"
        schema_name      = "curated"
        volume_type      = "external"
        storage_location = "s3://example-bucket/external-volume"
      }
      "same-name-other-schema" = {
        name         = "example-managed"
        catalog_name = "analytics"
        schema_name  = "staging"
        volume_type  = "MANAGED"
      }
    }
  }

  assert {
    condition     = length(output.volume_ids) == 3 && length(output.volume_paths) == 3
    error_message = "expected three volumes and volume-path outputs."
  }

  assert {
    condition = (
      databricks_volume.this["managed"].volume_type == "MANAGED" &&
      databricks_volume.this["managed"].name == "example-managed" &&
      databricks_volume.this["managed"].catalog_name == "analytics" &&
      databricks_volume.this["managed"].schema_name == "raw" &&
      databricks_volume.this["managed"].storage_location == null &&
      databricks_volume.this["managed"].owner == "account users" &&
      databricks_volume.this["managed"].comment == "managed by terraform"
    )
    error_message = "a managed volume must canonicalize volume_type and pass optional fields."
  }

  assert {
    condition = (
      databricks_volume.this["external"].volume_type == "EXTERNAL" &&
      databricks_volume.this["external"].storage_location == "s3://example-bucket/external-volume"
    )
    error_message = "an external volume must canonicalize volume_type and pass storage_location."
  }

  assert {
    condition     = databricks_volume.this["same-name-other-schema"].schema_name == "staging"
    error_message = "the same volume name in a different schema must be allowed."
  }
}

run "rejects_blank_map_key" {
  command = plan

  variables {
    volumes = {
      " " = { name = "example", catalog_name = "analytics", schema_name = "raw", volume_type = "MANAGED" }
    }
  }

  expect_failures = [var.volumes]
}

run "rejects_blank_name" {
  command = plan

  variables {
    volumes = {
      "main" = { name = " ", catalog_name = "analytics", schema_name = "raw", volume_type = "MANAGED" }
    }
  }

  expect_failures = [var.volumes]
}

run "rejects_blank_catalog_name" {
  command = plan

  variables {
    volumes = {
      "main" = { name = "example", catalog_name = " ", schema_name = "raw", volume_type = "MANAGED" }
    }
  }

  expect_failures = [var.volumes]
}

run "rejects_blank_schema_name" {
  command = plan

  variables {
    volumes = {
      "main" = { name = "example", catalog_name = "analytics", schema_name = " ", volume_type = "MANAGED" }
    }
  }

  expect_failures = [var.volumes]
}

run "rejects_dot_in_name" {
  command = plan

  variables {
    volumes = {
      "main" = { name = "example.volume", catalog_name = "analytics", schema_name = "raw", volume_type = "MANAGED" }
    }
  }

  expect_failures = [var.volumes]
}

run "rejects_dot_in_catalog_name" {
  command = plan

  variables {
    volumes = {
      "main" = { name = "example", catalog_name = "analytics.prod", schema_name = "raw", volume_type = "MANAGED" }
    }
  }

  expect_failures = [var.volumes]
}

run "rejects_dot_in_schema_name" {
  command = plan

  variables {
    volumes = {
      "main" = { name = "example", catalog_name = "analytics", schema_name = "raw.v2", volume_type = "MANAGED" }
    }
  }

  expect_failures = [var.volumes]
}

run "rejects_duplicate_full_name" {
  command = plan

  variables {
    volumes = {
      "first"  = { name = "Example", catalog_name = "analytics", schema_name = "raw", volume_type = "MANAGED" }
      "second" = { name = "example", catalog_name = "Analytics", schema_name = "RAW", volume_type = "MANAGED" }
    }
  }

  expect_failures = [var.volumes]
}

run "rejects_invalid_volume_type" {
  command = plan

  variables {
    volumes = {
      "main" = { name = "example", catalog_name = "analytics", schema_name = "raw", volume_type = "SNAPSHOT" }
    }
  }

  expect_failures = [var.volumes]
}

run "rejects_external_without_storage_location" {
  command = plan

  variables {
    volumes = {
      "main" = { name = "example", catalog_name = "analytics", schema_name = "raw", volume_type = "EXTERNAL" }
    }
  }

  expect_failures = [var.volumes]
}

run "rejects_external_with_blank_storage_location" {
  command = plan

  variables {
    volumes = {
      "main" = { name = "example", catalog_name = "analytics", schema_name = "raw", volume_type = "EXTERNAL", storage_location = " " }
    }
  }

  expect_failures = [var.volumes]
}

run "rejects_managed_with_storage_location" {
  command = plan

  variables {
    volumes = {
      "main" = { name = "example", catalog_name = "analytics", schema_name = "raw", volume_type = "MANAGED", storage_location = "s3://example-bucket/path" }
    }
  }

  expect_failures = [var.volumes]
}

run "rejects_blank_owner" {
  command = plan

  variables {
    volumes = {
      "main" = { name = "example", catalog_name = "analytics", schema_name = "raw", volume_type = "MANAGED", owner = " " }
    }
  }

  expect_failures = [var.volumes]
}
