mock_provider "databricks" {}

run "basic_warehouse" {
  command = plan

  variables {
    warehouses = {
      "main" = {
        name         = "analytics"
        cluster_size = "Small"
      }
    }
  }

  assert {
    condition     = length(keys(output.warehouse_ids)) == 1 && databricks_sql_endpoint.this["main"].name == "analytics" && databricks_sql_endpoint.this["main"].cluster_size == "Small"
    error_message = "expected one warehouse with the configured name and size."
  }
}

run "lowercase_cluster_size_is_canonicalized" {
  command = plan

  variables {
    warehouses = {
      "main" = {
        name         = "analytics"
        cluster_size = "small"
      }
    }
  }

  assert {
    condition     = databricks_sql_endpoint.this["main"].cluster_size == "Small"
    error_message = "cluster_size must be normalized to the API spelling."
  }
}

run "realtime_with_omitted_optional_fields" {
  command = plan

  variables {
    warehouses = {
      "rt" = {
        name           = "realtime"
        cluster_size   = "2X-Small"
        warehouse_type = "REALTIME"
      }
    }
  }

  assert {
    condition     = databricks_sql_endpoint.this["rt"].warehouse_type == "REALTIME"
    error_message = "REALTIME with omitted optional fields must be accepted."
  }
}

run "tags_are_sorted" {
  command = plan

  variables {
    warehouses = {
      "main" = {
        name         = "analytics"
        cluster_size = "Small"
        tags         = { team = "analytics", env = "dev" }
      }
    }
  }

  assert {
    condition     = databricks_sql_endpoint.this["main"].tags[0].custom_tags[0].key == "env" && databricks_sql_endpoint.this["main"].tags[0].custom_tags[1].key == "team"
    error_message = "custom_tags must be emitted in sorted key order."
  }
}

run "rejects_blank_map_key" {
  command = plan

  variables {
    warehouses = {
      " " = { name = "analytics", cluster_size = "Small" }
    }
  }

  expect_failures = [var.warehouses]
}

run "rejects_blank_name" {
  command = plan

  variables {
    warehouses = {
      "main" = { name = " ", cluster_size = "Small" }
    }
  }

  expect_failures = [var.warehouses]
}

run "rejects_duplicate_names" {
  command = plan

  variables {
    warehouses = {
      "one" = { name = "Analytics", cluster_size = "Small" }
      "two" = { name = "analytics", cluster_size = "Small" }
    }
  }

  expect_failures = [var.warehouses]
}

run "rejects_unknown_cluster_size" {
  command = plan

  variables {
    warehouses = {
      "main" = { name = "analytics", cluster_size = "Huge" }
    }
  }

  expect_failures = [var.warehouses]
}

run "rejects_fractional_min_clusters" {
  command = plan

  variables {
    warehouses = {
      "main" = {
        name             = "analytics"
        cluster_size     = "Small"
        min_num_clusters = 1.5
        max_num_clusters = 2
      }
    }
  }

  expect_failures = [var.warehouses]
}

run "rejects_min_clusters_below_one" {
  command = plan

  variables {
    warehouses = {
      "main" = {
        name             = "analytics"
        cluster_size     = "Small"
        min_num_clusters = 0
      }
    }
  }

  expect_failures = [var.warehouses]
}

run "rejects_max_clusters_above_cap" {
  command = plan

  variables {
    warehouses = {
      "main" = {
        name             = "analytics"
        cluster_size     = "Small"
        max_num_clusters = 41
      }
    }
  }

  expect_failures = [var.warehouses]
}

run "rejects_min_above_omitted_max" {
  command = plan

  variables {
    warehouses = {
      "main" = {
        name             = "analytics"
        cluster_size     = "Small"
        min_num_clusters = 2
      }
    }
  }

  expect_failures = [var.warehouses]
}

run "rejects_negative_auto_stop" {
  command = plan

  variables {
    warehouses = {
      "main" = {
        name           = "analytics"
        cluster_size   = "Small"
        auto_stop_mins = -1
      }
    }
  }

  expect_failures = [var.warehouses]
}

run "rejects_fractional_auto_stop" {
  command = plan

  variables {
    warehouses = {
      "main" = {
        name           = "analytics"
        cluster_size   = "Small"
        auto_stop_mins = 1.5
      }
    }
  }

  expect_failures = [var.warehouses]
}

run "rejects_realtime_short_auto_stop" {
  command = plan

  variables {
    warehouses = {
      "rt" = {
        name           = "realtime"
        cluster_size   = "2X-Small"
        warehouse_type = "REALTIME"
        auto_stop_mins = 1
      }
    }
  }

  expect_failures = [var.warehouses]
}

run "rejects_realtime_multiple_clusters" {
  command = plan

  variables {
    warehouses = {
      "rt" = {
        name             = "realtime"
        cluster_size     = "2X-Small"
        warehouse_type   = "REALTIME"
        min_num_clusters = 2
        max_num_clusters = 2
      }
    }
  }

  expect_failures = [var.warehouses]
}

run "rejects_realtime_min_clusters" {
  command = plan

  variables {
    warehouses = {
      "rt" = {
        name             = "realtime"
        cluster_size     = "2X-Small"
        warehouse_type   = "REALTIME"
        min_num_clusters = 2
        max_num_clusters = 2
      }
    }
  }

  expect_failures = [var.warehouses]
}

run "rejects_realtime_max_clusters" {
  command = plan

  variables {
    warehouses = {
      "rt" = {
        name             = "realtime"
        cluster_size     = "2X-Small"
        warehouse_type   = "REALTIME"
        max_num_clusters = 2
      }
    }
  }

  expect_failures = [var.warehouses]
}

run "rejects_realtime_without_photon" {
  command = plan

  variables {
    warehouses = {
      "rt" = {
        name           = "realtime"
        cluster_size   = "2X-Small"
        warehouse_type = "REALTIME"
        enable_photon  = false
      }
    }
  }

  expect_failures = [var.warehouses]
}

run "rejects_realtime_without_serverless" {
  command = plan

  variables {
    warehouses = {
      "rt" = {
        name                      = "realtime"
        cluster_size              = "2X-Small"
        warehouse_type            = "REALTIME"
        enable_serverless_compute = false
      }
    }
  }

  expect_failures = [var.warehouses]
}

run "rejects_realtime_reliability_spot" {
  command = plan

  variables {
    warehouses = {
      "rt" = {
        name                 = "realtime"
        cluster_size         = "2X-Small"
        warehouse_type       = "REALTIME"
        spot_instance_policy = "RELIABILITY_OPTIMIZED"
      }
    }
  }

  expect_failures = [var.warehouses]
}

run "rejects_serverless_classic" {
  command = plan

  variables {
    warehouses = {
      "main" = {
        name                      = "analytics"
        cluster_size              = "Small"
        warehouse_type            = "CLASSIC"
        enable_serverless_compute = true
      }
    }
  }

  expect_failures = [var.warehouses]
}

run "rejects_invalid_warehouse_type" {
  command = plan

  variables {
    warehouses = {
      "main" = {
        name           = "analytics"
        cluster_size   = "Small"
        warehouse_type = "ANALYTICS"
      }
    }
  }

  expect_failures = [var.warehouses]
}

run "rejects_invalid_spot_policy" {
  command = plan

  variables {
    warehouses = {
      "main" = {
        name                 = "analytics"
        cluster_size         = "Small"
        spot_instance_policy = "CHEAPEST"
      }
    }
  }

  expect_failures = [var.warehouses]
}

run "rejects_invalid_channel" {
  command = plan

  variables {
    warehouses = {
      "main" = {
        name         = "analytics"
        cluster_size = "Small"
        channel      = "CHANNEL_NAME_BETA"
      }
    }
  }

  expect_failures = [var.warehouses]
}

run "rejects_blank_tag_key" {
  command = plan

  variables {
    warehouses = {
      "main" = {
        name         = "analytics"
        cluster_size = "Small"
        tags         = { " " = "value" }
      }
    }
  }

  expect_failures = [var.warehouses]
}

run "empty_inputs" {
  command = plan

  variables {
    warehouses = {}
  }

  assert {
    condition     = length(keys(output.warehouse_ids)) == 0 && length(keys(output.jdbc_urls)) == 0
    error_message = "empty inputs must plan no resources and empty outputs."
  }
}

run "omitted_inputs" {
  command = plan

  assert {
    condition     = length(keys(output.warehouse_ids)) == 0 && length(keys(output.jdbc_urls)) == 0
    error_message = "omitted inputs must plan no resources and empty outputs."
  }
}
