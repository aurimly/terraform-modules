mock_provider "databricks" {}

run "autoscaling_cluster_with_init_scripts" {
  command = plan

  variables {
    clusters = {
      "etl" = {
        cluster_name            = "etl"
        spark_version           = "15.4.x-scala2.12"
        node_type_id            = "m5.xlarge"
        autoscale               = { min_workers = 1, max_workers = 4 }
        autotermination_minutes = 30
        data_security_mode      = "USER_ISOLATION"
        custom_tags             = { team = "data" }
        spark_conf              = { "spark.databricks.delta.preview.enabled" = "true" }
        init_scripts = [
          { type = "volumes", destination = "/Volumes/main/default/init/a.sh" },
          { type = "workspace", destination = "/Users/example/init/b.sh" },
          { type = "s3", destination = "s3://example-bucket/init/c.sh" },
        ]
      }
    }
  }

  assert {
    condition     = databricks_cluster.this["etl"].autoscale[0].min_workers == 1 && databricks_cluster.this["etl"].autoscale[0].max_workers == 4
    error_message = "autoscale bounds must be wired."
  }

  assert {
    condition     = databricks_cluster.this["etl"].init_scripts[0].volumes[0].destination == "/Volumes/main/default/init/a.sh" && databricks_cluster.this["etl"].init_scripts[1].workspace[0].destination == "/Users/example/init/b.sh" && databricks_cluster.this["etl"].init_scripts[2].s3[0].destination == "s3://example-bucket/init/c.sh"
    error_message = "init script order and typed blocks must be preserved."
  }
}

run "fixed_zero_worker_cluster" {
  command = plan

  variables {
    clusters = {
      "single" = {
        cluster_name  = "single"
        spark_version = "15.4.x-scala2.12"
        node_type_id  = "m5.xlarge"
        num_workers   = 0
      }
    }
  }

  assert {
    condition     = databricks_cluster.this["single"].num_workers == 0 && length(databricks_cluster.this["single"].autoscale) == 0
    error_message = "num_workers = 0 must be accepted without an autoscale block."
  }
}

run "pool_cluster" {
  command = plan

  variables {
    clusters = {
      "pooled" = {
        cluster_name            = "pooled"
        spark_version           = "15.4.x-scala2.12"
        instance_pool_id        = "pool-123"
        driver_instance_pool_id = "pool-driver-123"
        num_workers             = 2
      }
    }
  }

  assert {
    condition     = databricks_cluster.this["pooled"].instance_pool_id == "pool-123" && databricks_cluster.this["pooled"].driver_instance_pool_id == "pool-driver-123"
    error_message = "pool-based node selection must be wired."
  }
}

run "policy_node_selection" {
  command = plan

  variables {
    clusters = {
      "policy" = {
        cluster_name                = "policy"
        spark_version               = "15.4.x-scala2.12"
        policy_id                   = "policy-123"
        apply_policy_default_values = true
        num_workers                 = 1
      }
    }
  }

  assert {
    condition     = databricks_cluster.this["policy"].policy_id == "policy-123" && databricks_cluster.this["policy"].apply_policy_default_values == true
    error_message = "policy-based node selection must be wired."
  }
}

run "single_user_mode" {
  command = plan

  variables {
    clusters = {
      "single" = {
        cluster_name       = "single"
        spark_version      = "15.4.x-scala2.12"
        node_type_id       = "m5.xlarge"
        num_workers        = 1
        data_security_mode = "single_user"
        single_user_name   = "user@example.com"
      }
    }
  }

  assert {
    condition     = databricks_cluster.this["single"].data_security_mode == "SINGLE_USER"
    error_message = "data_security_mode must be normalized to uppercase."
  }
}

run "rejects_blank_map_key" {
  command = plan

  variables {
    clusters = {
      " " = {
        cluster_name  = "test"
        spark_version = "15.4.x-scala2.12"
        node_type_id  = "m5.xlarge"
        num_workers   = 1
      }
    }
  }

  expect_failures = [var.clusters]
}

run "rejects_blank_cluster_name" {
  command = plan

  variables {
    clusters = {
      "test" = {
        cluster_name  = " "
        spark_version = "15.4.x-scala2.12"
        node_type_id  = "m5.xlarge"
        num_workers   = 1
      }
    }
  }

  expect_failures = [var.clusters]
}

run "rejects_blank_spark_version" {
  command = plan

  variables {
    clusters = {
      "test" = {
        cluster_name  = "test"
        spark_version = " "
        node_type_id  = "m5.xlarge"
        num_workers   = 1
      }
    }
  }

  expect_failures = [var.clusters]
}

run "rejects_both_sizing_modes" {
  command = plan

  variables {
    clusters = {
      "test" = {
        cluster_name  = "test"
        spark_version = "15.4.x-scala2.12"
        node_type_id  = "m5.xlarge"
        num_workers   = 1
        autoscale     = { min_workers = 1, max_workers = 2 }
      }
    }
  }

  expect_failures = [var.clusters]
}

run "rejects_no_sizing_mode" {
  command = plan

  variables {
    clusters = {
      "test" = {
        cluster_name  = "test"
        spark_version = "15.4.x-scala2.12"
        node_type_id  = "m5.xlarge"
      }
    }
  }

  expect_failures = [var.clusters]
}

run "rejects_negative_workers" {
  command = plan

  variables {
    clusters = {
      "test" = {
        cluster_name  = "test"
        spark_version = "15.4.x-scala2.12"
        node_type_id  = "m5.xlarge"
        num_workers   = -1
      }
    }
  }

  expect_failures = [var.clusters]
}

run "rejects_fractional_workers" {
  command = plan

  variables {
    clusters = {
      "test" = {
        cluster_name  = "test"
        spark_version = "15.4.x-scala2.12"
        node_type_id  = "m5.xlarge"
        num_workers   = 1.5
      }
    }
  }

  expect_failures = [var.clusters]
}

run "rejects_autoscale_min_zero" {
  command = plan

  variables {
    clusters = {
      "test" = {
        cluster_name  = "test"
        spark_version = "15.4.x-scala2.12"
        node_type_id  = "m5.xlarge"
        autoscale     = { min_workers = 0, max_workers = 2 }
      }
    }
  }

  expect_failures = [var.clusters]
}

run "rejects_autoscale_max_not_greater" {
  command = plan

  variables {
    clusters = {
      "test" = {
        cluster_name  = "test"
        spark_version = "15.4.x-scala2.12"
        node_type_id  = "m5.xlarge"
        autoscale     = { min_workers = 2, max_workers = 2 }
      }
    }
  }

  expect_failures = [var.clusters]
}

run "rejects_fractional_autoscale" {
  command = plan

  variables {
    clusters = {
      "test" = {
        cluster_name  = "test"
        spark_version = "15.4.x-scala2.12"
        node_type_id  = "m5.xlarge"
        autoscale     = { min_workers = 1.5, max_workers = 3 }
      }
    }
  }

  expect_failures = [var.clusters]
}

run "rejects_node_and_pool" {
  command = plan

  variables {
    clusters = {
      "test" = {
        cluster_name     = "test"
        spark_version    = "15.4.x-scala2.12"
        node_type_id     = "m5.xlarge"
        instance_pool_id = "pool-123"
        num_workers      = 1
      }
    }
  }

  expect_failures = [var.clusters]
}

run "rejects_driver_pool_with_node_type" {
  command = plan

  variables {
    clusters = {
      "test" = {
        cluster_name            = "test"
        spark_version           = "15.4.x-scala2.12"
        node_type_id            = "m5.xlarge"
        driver_instance_pool_id = "pool-driver-123"
        num_workers             = 1
      }
    }
  }

  expect_failures = [var.clusters]
}

run "rejects_driver_node_type_with_pool" {
  command = plan

  variables {
    clusters = {
      "test" = {
        cluster_name        = "test"
        spark_version       = "15.4.x-scala2.12"
        instance_pool_id    = "pool-123"
        driver_node_type_id = "m5.xlarge"
        num_workers         = 1
      }
    }
  }

  expect_failures = [var.clusters]
}

run "rejects_driver_pool_without_worker_pool" {
  command = plan

  variables {
    clusters = {
      "test" = {
        cluster_name                = "test"
        spark_version               = "15.4.x-scala2.12"
        policy_id                   = "policy-123"
        apply_policy_default_values = true
        driver_instance_pool_id     = "pool-driver-123"
        num_workers                 = 1
      }
    }
  }

  expect_failures = [var.clusters]
}

run "rejects_missing_node_selection" {
  command = plan

  variables {
    clusters = {
      "test" = {
        cluster_name  = "test"
        spark_version = "15.4.x-scala2.12"
        num_workers   = 1
      }
    }
  }

  expect_failures = [var.clusters]
}

run "rejects_policy_without_apply_defaults" {
  command = plan

  variables {
    clusters = {
      "test" = {
        cluster_name  = "test"
        spark_version = "15.4.x-scala2.12"
        policy_id     = "policy-123"
        num_workers   = 1
      }
    }
  }

  expect_failures = [var.clusters]
}

run "rejects_policy_driver_node_type" {
  command = plan

  variables {
    clusters = {
      "test" = {
        cluster_name                = "test"
        spark_version               = "15.4.x-scala2.12"
        policy_id                   = "policy-123"
        apply_policy_default_values = true
        driver_node_type_id         = "m5.xlarge"
        num_workers                 = 1
      }
    }
  }

  expect_failures = [var.clusters]
}

run "rejects_five_minute_autotermination" {
  command = plan

  variables {
    clusters = {
      "test" = {
        cluster_name            = "test"
        spark_version           = "15.4.x-scala2.12"
        node_type_id            = "m5.xlarge"
        num_workers             = 1
        autotermination_minutes = 5
      }
    }
  }

  expect_failures = [var.clusters]
}

run "rejects_short_autotermination" {
  command = plan

  variables {
    clusters = {
      "test" = {
        cluster_name            = "test"
        spark_version           = "15.4.x-scala2.12"
        node_type_id            = "m5.xlarge"
        num_workers             = 1
        autotermination_minutes = 9
      }
    }
  }

  expect_failures = [var.clusters]
}

run "rejects_long_autotermination" {
  command = plan

  variables {
    clusters = {
      "test" = {
        cluster_name            = "test"
        spark_version           = "15.4.x-scala2.12"
        node_type_id            = "m5.xlarge"
        num_workers             = 1
        autotermination_minutes = 10001
      }
    }
  }

  expect_failures = [var.clusters]
}

run "rejects_fractional_autotermination" {
  command = plan

  variables {
    clusters = {
      "test" = {
        cluster_name            = "test"
        spark_version           = "15.4.x-scala2.12"
        node_type_id            = "m5.xlarge"
        num_workers             = 1
        autotermination_minutes = 30.5
      }
    }
  }

  expect_failures = [var.clusters]
}

run "rejects_single_user_without_name" {
  command = plan

  variables {
    clusters = {
      "test" = {
        cluster_name       = "test"
        spark_version      = "15.4.x-scala2.12"
        node_type_id       = "m5.xlarge"
        num_workers        = 1
        data_security_mode = "SINGLE_USER"
      }
    }
  }

  expect_failures = [var.clusters]
}

run "rejects_single_user_name_outside_mode" {
  command = plan

  variables {
    clusters = {
      "test" = {
        cluster_name       = "test"
        spark_version      = "15.4.x-scala2.12"
        node_type_id       = "m5.xlarge"
        num_workers        = 1
        data_security_mode = "USER_ISOLATION"
        single_user_name   = "user@example.com"
      }
    }
  }

  expect_failures = [var.clusters]
}

run "rejects_invalid_runtime_engine" {
  command = plan

  variables {
    clusters = {
      "test" = {
        cluster_name   = "test"
        spark_version  = "15.4.x-scala2.12"
        node_type_id   = "m5.xlarge"
        num_workers    = 1
        runtime_engine = "GPU"
      }
    }
  }

  expect_failures = [var.clusters]
}

run "rejects_too_many_init_scripts" {
  command = plan

  variables {
    clusters = {
      "test" = {
        cluster_name  = "test"
        spark_version = "15.4.x-scala2.12"
        node_type_id  = "m5.xlarge"
        num_workers   = 1
        init_scripts = [
          for i in range(11) : { type = "workspace", destination = "/Users/example/init/${i}.sh" }
        ]
      }
    }
  }

  expect_failures = [var.clusters]
}

run "rejects_file_init_script" {
  command = plan

  variables {
    clusters = {
      "test" = {
        cluster_name  = "test"
        spark_version = "15.4.x-scala2.12"
        node_type_id  = "m5.xlarge"
        num_workers   = 1
        init_scripts  = [{ type = "FILE", destination = "/dbfs/init.sh" }]
      }
    }
  }

  expect_failures = [var.clusters]
}

run "rejects_blank_init_script_destination" {
  command = plan

  variables {
    clusters = {
      "test" = {
        cluster_name  = "test"
        spark_version = "15.4.x-scala2.12"
        node_type_id  = "m5.xlarge"
        num_workers   = 1
        init_scripts  = [{ type = "VOLUMES", destination = " " }]
      }
    }
  }

  expect_failures = [var.clusters]
}

run "rejects_blank_custom_tag_key" {
  command = plan

  variables {
    clusters = {
      "test" = {
        cluster_name  = "test"
        spark_version = "15.4.x-scala2.12"
        node_type_id  = "m5.xlarge"
        num_workers   = 1
        custom_tags   = { " " = "value" }
      }
    }
  }

  expect_failures = [var.clusters]
}

run "zero_autotermination" {
  command = plan

  variables {
    clusters = {
      "test" = {
        cluster_name            = "test"
        spark_version           = "15.4.x-scala2.12"
        node_type_id            = "m5.xlarge"
        num_workers             = 1
        autotermination_minutes = 0
      }
    }
  }

  assert {
    condition     = databricks_cluster.this["test"].autotermination_minutes == 0
    error_message = "autotermination 0 (disabled) must be accepted."
  }
}

run "rejects_whitespace_single_user_name_outside_mode" {
  command = plan

  variables {
    clusters = {
      "test" = {
        cluster_name       = "test"
        spark_version      = "15.4.x-scala2.12"
        node_type_id       = "m5.xlarge"
        num_workers        = 1
        data_security_mode = "USER_ISOLATION"
        single_user_name   = " "
      }
    }
  }

  expect_failures = [var.clusters]
}

run "empty_inputs" {
  command = plan

  variables {
    clusters = {}
  }

  assert {
    condition     = length(keys(output.cluster_ids)) == 0 && length(keys(output.cluster_urls)) == 0
    error_message = "empty inputs must plan no resources and empty outputs."
  }
}

run "omitted_inputs" {
  command = plan

  assert {
    condition     = length(keys(output.cluster_ids)) == 0 && length(keys(output.cluster_urls)) == 0
    error_message = "omitted inputs must plan no resources and empty outputs."
  }
}
