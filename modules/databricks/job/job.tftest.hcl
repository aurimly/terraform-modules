mock_provider "databricks" {}

run "empty_map" {
  command = plan

  assert {
    condition     = length(output.job_ids) == 0 && length(output.job_urls) == 0
    error_message = "an empty map must produce no outputs."
  }
}

run "valid_jobs" {
  command = plan

  variables {
    jobs = {
      "etl" = {
        name            = "Example ETL"
        description     = "Example nightly job"
        tags            = { workload = "example" }
        timeout_seconds = 0
        schedule = {
          quartz_cron_expression = "0 0 2 * * ?"
          timezone_id            = "UTC"
        }
        run_as = {
          user_name = "owner@example.com"
        }
        tasks = {
          "summarize" = {
            existing_cluster_id = "0123-456789-abcdef"
            depends_on          = ["prepare"]
            notebook_task = {
              notebook_path = "/Repos/example/summarize"
            }
          }
          "run" = {
            existing_cluster_id = "0123-456789-abcdef"
            depends_on          = ["summarize", "prepare"]
            spark_python_task = {
              python_file = "/Repos/example/run.py"
              parameters  = ["--beta", "--alpha", ""]
            }
          }
          "prepare" = {
            existing_cluster_id = "0123-456789-abcdef"
            notebook_task = {
              notebook_path   = "/Repos/example/prepare"
              base_parameters = { env = "example" }
            }
          }
        }
      }
      "manual" = {
        name = "Example Manual"
        tasks = {
          "only" = {
            existing_cluster_id = "0123-456789-abcdef"
            notebook_task = {
              notebook_path = "/Repos/example/only"
            }
          }
        }
      }
    }
  }

  assert {
    condition     = length(output.job_ids) == 2 && length(output.job_urls) == 2
    error_message = "expected two job outputs."
  }

  assert {
    condition = (
      databricks_job.this["etl"].name == "Example ETL" &&
      databricks_job.this["etl"].description == "Example nightly job" &&
      databricks_job.this["etl"].tags["workload"] == "example" &&
      databricks_job.this["etl"].timeout_seconds == 0 &&
      databricks_job.this["etl"].schedule[0].quartz_cron_expression == "0 0 2 * * ?" &&
      databricks_job.this["etl"].schedule[0].timezone_id == "UTC" &&
      databricks_job.this["etl"].schedule[0].pause_status == "PAUSED" &&
      databricks_job.this["etl"].run_as[0].user_name == "owner@example.com"
    )
    error_message = "job fields, default PAUSED schedule and run_as must be wired."
  }

  assert {
    condition = (
      length(databricks_job.this["etl"].task) == 3 &&
      databricks_job.this["etl"].task[0].task_key == "prepare" &&
      databricks_job.this["etl"].task[0].notebook_task[0].notebook_path == "/Repos/example/prepare" &&
      databricks_job.this["etl"].task[0].notebook_task[0].base_parameters["env"] == "example" &&
      length(databricks_job.this["etl"].task[0].depends_on) == 0
    )
    error_message = "tasks must be sorted by task key with notebook path and base parameters wired."
  }

  assert {
    condition = (
      databricks_job.this["etl"].task[1].task_key == "run" &&
      databricks_job.this["etl"].task[1].spark_python_task[0].python_file == "/Repos/example/run.py" &&
      databricks_job.this["etl"].task[1].spark_python_task[0].parameters[0] == "--beta" &&
      databricks_job.this["etl"].task[1].spark_python_task[0].parameters[1] == "--alpha" &&
      databricks_job.this["etl"].task[1].spark_python_task[0].parameters[2] == "" &&
      length(databricks_job.this["etl"].task[1].depends_on) == 2 &&
      databricks_job.this["etl"].task[1].depends_on[0].task_key == "prepare" &&
      databricks_job.this["etl"].task[1].depends_on[1].task_key == "summarize"
    )
    error_message = "Python task parameters must preserve order and dependencies must be sorted."
  }

  assert {
    condition = (
      databricks_job.this["etl"].task[2].task_key == "summarize" &&
      databricks_job.this["etl"].task[2].notebook_task[0].notebook_path == "/Repos/example/summarize" &&
      length(databricks_job.this["etl"].task[2].depends_on) == 1 &&
      databricks_job.this["etl"].task[2].depends_on[0].task_key == "prepare"
    )
    error_message = "summarize task must depend on prepare."
  }

  assert {
    condition = (
      length(databricks_job.this["manual"].schedule) == 0 &&
      length(databricks_job.this["manual"].run_as) == 0 &&
      databricks_job.this["manual"].task[0].task_key == "only" &&
      databricks_job.this["manual"].task[0].notebook_task[0].notebook_path == "/Repos/example/only"
    )
    error_message = "unscheduled manual job must have no schedule or run_as block."
  }
}

run "valid_explicit_unpaused_and_service_principal_run_as" {
  command = plan

  variables {
    jobs = {
      "main" = {
        name                = "Example Unpaused"
        max_concurrent_runs = 1000
        schedule = {
          quartz_cron_expression = "0 0/5 * * * ?"
          timezone_id            = "Europe/Berlin"
          pause_status           = "unpaused"
        }
        run_as = {
          service_principal_name = "11111111-2222-3333-4444-555555555555"
        }
        tasks = {
          "task" = {
            existing_cluster_id = "0123-456789-abcdef"
            notebook_task = {
              notebook_path = "/Repos/example/task"
            }
          }
        }
      }
    }
  }

  assert {
    condition = (
      databricks_job.this["main"].schedule[0].pause_status == "UNPAUSED" &&
      databricks_job.this["main"].max_concurrent_runs == 1000 &&
      databricks_job.this["main"].run_as[0].service_principal_name == "11111111-2222-3333-4444-555555555555"
    )
    error_message = "lowercase pause_status must normalize to UNPAUSED and service principal run_as must pass through."
  }
}

run "valid_concurrency_one" {
  command = plan

  variables {
    jobs = {
      "main" = {
        name                = "Example One"
        max_concurrent_runs = 1
        tasks = {
          "task" = {
            existing_cluster_id = "0123-456789-abcdef"
            notebook_task = {
              notebook_path = "/Repos/example/task"
            }
          }
        }
      }
    }
  }

  assert {
    condition     = databricks_job.this["main"].max_concurrent_runs == 1
    error_message = "max_concurrent_runs = 1 must be accepted."
  }
}

run "valid_100_tasks" {
  command = plan

  variables {
    jobs = {
      "big" = {
        name = "Example 100 Tasks"
        tasks = {
          for i in range(100) : "task${i}" => {
            existing_cluster_id = "0123-456789-abcdef"
            notebook_task = {
              notebook_path = "/Repos/example/task${i}"
            }
          }
        }
      }
    }
  }

  assert {
    condition     = length(databricks_job.this["big"].task) == 100
    error_message = "100 tasks must be accepted."
  }
}

run "valid_25_tags" {
  command = plan

  variables {
    jobs = {
      "tagged" = {
        name = "Example 25 Tags"
        tags = {
          for i in range(25) : "tag${i}" => "value${i}"
        }
        tasks = {
          "task" = {
            existing_cluster_id = "0123-456789-abcdef"
            notebook_task = {
              notebook_path = "/Repos/example/task"
            }
          }
        }
      }
    }
  }

  assert {
    condition     = length(databricks_job.this["tagged"].tags) == 25
    error_message = "25 tags must be accepted."
  }
}

run "rejects_blank_top_key" {
  command = plan

  variables {
    jobs = {
      " " = {
        name = "Example Job"
        tasks = {
          "task" = {
            existing_cluster_id = "0123-456789-abcdef"
            notebook_task = {
              notebook_path = "/Repos/example/task"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.jobs]
}

run "rejects_null_top_map" {
  command = plan

  variables {
    jobs = null
  }

  expect_failures = [var.jobs]
}

run "rejects_null_entry" {
  command = plan

  variables {
    jobs = {
      "main" = null
    }
  }

  expect_failures = [var.jobs]
}

run "rejects_blank_name" {
  command = plan

  variables {
    jobs = {
      "main" = {
        name = " "
        tasks = {
          "task" = {
            existing_cluster_id = "0123-456789-abcdef"
            notebook_task = {
              notebook_path = "/Repos/example/task"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.jobs]
}

run "rejects_null_tasks" {
  command = plan

  variables {
    jobs = {
      "main" = {
        name  = "Example Job"
        tasks = null
      }
    }
  }

  expect_failures = [var.jobs]
}

run "rejects_empty_tasks" {
  command = plan

  variables {
    jobs = {
      "main" = {
        name  = "Example Job"
        tasks = {}
      }
    }
  }

  expect_failures = [var.jobs]
}

run "rejects_blank_task_key" {
  command = plan

  variables {
    jobs = {
      "main" = {
        name = "Example Job"
        tasks = {
          " " = {
            existing_cluster_id = "0123-456789-abcdef"
            notebook_task = {
              notebook_path = "/Repos/example/task"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.jobs]
}

run "rejects_null_task_entry" {
  command = plan

  variables {
    jobs = {
      "main" = {
        name = "Example Job"
        tasks = {
          "task" = null
        }
      }
    }
  }

  expect_failures = [var.jobs]
}

run "rejects_neither_task_block" {
  command = plan

  variables {
    jobs = {
      "main" = {
        name = "Example Job"
        tasks = {
          "task" = {
            existing_cluster_id = "0123-456789-abcdef"
          }
        }
      }
    }
  }

  expect_failures = [var.jobs]
}

run "rejects_both_task_blocks" {
  command = plan

  variables {
    jobs = {
      "main" = {
        name = "Example Job"
        tasks = {
          "task" = {
            existing_cluster_id = "0123-456789-abcdef"
            notebook_task = {
              notebook_path = "/Repos/example/task"
            }
            spark_python_task = {
              python_file = "/Repos/example/task.py"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.jobs]
}

run "rejects_relative_notebook_path" {
  command = plan

  variables {
    jobs = {
      "main" = {
        name = "Example Job"
        tasks = {
          "task" = {
            existing_cluster_id = "0123-456789-abcdef"
            notebook_task = {
              notebook_path = "Repos/example/task"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.jobs]
}

run "rejects_null_notebook_path" {
  command = plan

  variables {
    jobs = {
      "main" = {
        name = "Example Job"
        tasks = {
          "task" = {
            existing_cluster_id = "0123-456789-abcdef"
            notebook_task = {
              notebook_path = null
            }
          }
        }
      }
    }
  }

  expect_failures = [var.jobs]
}

run "rejects_relative_python_path" {
  command = plan

  variables {
    jobs = {
      "main" = {
        name = "Example Job"
        tasks = {
          "task" = {
            existing_cluster_id = "0123-456789-abcdef"
            spark_python_task = {
              python_file = "Repos/example/task.py"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.jobs]
}

run "rejects_null_python_path" {
  command = plan

  variables {
    jobs = {
      "main" = {
        name = "Example Job"
        tasks = {
          "task" = {
            existing_cluster_id = "0123-456789-abcdef"
            spark_python_task = {
              python_file = null
            }
          }
        }
      }
    }
  }

  expect_failures = [var.jobs]
}

run "rejects_blank_cluster_id" {
  command = plan

  variables {
    jobs = {
      "main" = {
        name = "Example Job"
        tasks = {
          "task" = {
            existing_cluster_id = " "
            notebook_task = {
              notebook_path = "/Repos/example/task"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.jobs]
}

run "rejects_blank_dependency" {
  command = plan

  variables {
    jobs = {
      "main" = {
        name = "Example Job"
        tasks = {
          "task" = {
            existing_cluster_id = "0123-456789-abcdef"
            depends_on          = [" "]
            notebook_task = {
              notebook_path = "/Repos/example/task"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.jobs]
}

run "rejects_self_dependency" {
  command = plan

  variables {
    jobs = {
      "main" = {
        name = "Example Job"
        tasks = {
          "task" = {
            existing_cluster_id = "0123-456789-abcdef"
            depends_on          = ["task"]
            notebook_task = {
              notebook_path = "/Repos/example/task"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.jobs]
}

run "rejects_missing_dependency" {
  command = plan

  variables {
    jobs = {
      "main" = {
        name = "Example Job"
        tasks = {
          "task" = {
            existing_cluster_id = "0123-456789-abcdef"
            depends_on          = ["other"]
            notebook_task = {
              notebook_path = "/Repos/example/task"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.jobs]
}

run "rejects_null_dependency" {
  command = plan

  variables {
    jobs = {
      "main" = {
        name = "Example Job"
        tasks = {
          "task" = {
            existing_cluster_id = "0123-456789-abcdef"
            depends_on          = toset([null])
            notebook_task = {
              notebook_path = "/Repos/example/task"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.jobs]
}

run "rejects_blank_base_parameter_key" {
  command = plan

  variables {
    jobs = {
      "main" = {
        name = "Example Job"
        tasks = {
          "task" = {
            existing_cluster_id = "0123-456789-abcdef"
            notebook_task = {
              notebook_path   = "/Repos/example/task"
              base_parameters = { " " = "value" }
            }
          }
        }
      }
    }
  }

  expect_failures = [var.jobs]
}

run "rejects_null_base_parameter_value" {
  command = plan

  variables {
    jobs = {
      "main" = {
        name = "Example Job"
        tasks = {
          "task" = {
            existing_cluster_id = "0123-456789-abcdef"
            notebook_task = {
              notebook_path   = "/Repos/example/task"
              base_parameters = { key = null }
            }
          }
        }
      }
    }
  }

  expect_failures = [var.jobs]
}

run "rejects_null_python_parameter" {
  command = plan

  variables {
    jobs = {
      "main" = {
        name = "Example Job"
        tasks = {
          "task" = {
            existing_cluster_id = "0123-456789-abcdef"
            spark_python_task = {
              python_file = "/Repos/example/task.py"
              parameters  = ["--flag", null]
            }
          }
        }
      }
    }
  }

  expect_failures = [var.jobs]
}

run "rejects_empty_run_as" {
  command = plan

  variables {
    jobs = {
      "main" = {
        name   = "Example Job"
        run_as = {}
        tasks = {
          "task" = {
            existing_cluster_id = "0123-456789-abcdef"
            notebook_task = {
              notebook_path = "/Repos/example/task"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.jobs]
}

run "rejects_both_run_as_selectors" {
  command = plan

  variables {
    jobs = {
      "main" = {
        name = "Example Job"
        run_as = {
          user_name              = "owner@example.com"
          service_principal_name = "11111111-2222-3333-4444-555555555555"
        }
        tasks = {
          "task" = {
            existing_cluster_id = "0123-456789-abcdef"
            notebook_task = {
              notebook_path = "/Repos/example/task"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.jobs]
}

run "rejects_blank_user_run_as" {
  command = plan

  variables {
    jobs = {
      "main" = {
        name = "Example Job"
        run_as = {
          user_name = " "
        }
        tasks = {
          "task" = {
            existing_cluster_id = "0123-456789-abcdef"
            notebook_task = {
              notebook_path = "/Repos/example/task"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.jobs]
}

run "rejects_blank_service_principal_run_as" {
  command = plan

  variables {
    jobs = {
      "main" = {
        name = "Example Job"
        run_as = {
          service_principal_name = " "
        }
        tasks = {
          "task" = {
            existing_cluster_id = "0123-456789-abcdef"
            notebook_task = {
              notebook_path = "/Repos/example/task"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.jobs]
}

run "rejects_invalid_pause_status" {
  command = plan

  variables {
    jobs = {
      "main" = {
        name = "Example Job"
        schedule = {
          quartz_cron_expression = "0 0 2 * * ?"
          timezone_id            = "UTC"
          pause_status           = "maybe"
        }
        tasks = {
          "task" = {
            existing_cluster_id = "0123-456789-abcdef"
            notebook_task = {
              notebook_path = "/Repos/example/task"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.jobs]
}

run "rejects_blank_cron" {
  command = plan

  variables {
    jobs = {
      "main" = {
        name = "Example Job"
        schedule = {
          quartz_cron_expression = " "
          timezone_id            = "UTC"
        }
        tasks = {
          "task" = {
            existing_cluster_id = "0123-456789-abcdef"
            notebook_task = {
              notebook_path = "/Repos/example/task"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.jobs]
}

run "rejects_blank_timezone" {
  command = plan

  variables {
    jobs = {
      "main" = {
        name = "Example Job"
        schedule = {
          quartz_cron_expression = "0 0 2 * * ?"
          timezone_id            = " "
        }
        tasks = {
          "task" = {
            existing_cluster_id = "0123-456789-abcdef"
            notebook_task = {
              notebook_path = "/Repos/example/task"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.jobs]
}

run "rejects_negative_concurrency" {
  command = plan

  variables {
    jobs = {
      "main" = {
        name                = "Example Job"
        max_concurrent_runs = -1
        tasks = {
          "task" = {
            existing_cluster_id = "0123-456789-abcdef"
            notebook_task = {
              notebook_path = "/Repos/example/task"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.jobs]
}

run "rejects_zero_concurrency" {
  command = plan

  variables {
    jobs = {
      "main" = {
        name                = "Example Job"
        max_concurrent_runs = 0
        tasks = {
          "task" = {
            existing_cluster_id = "0123-456789-abcdef"
            notebook_task = {
              notebook_path = "/Repos/example/task"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.jobs]
}

run "rejects_fractional_concurrency" {
  command = plan

  variables {
    jobs = {
      "main" = {
        name                = "Example Job"
        max_concurrent_runs = 1.5
        tasks = {
          "task" = {
            existing_cluster_id = "0123-456789-abcdef"
            notebook_task = {
              notebook_path = "/Repos/example/task"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.jobs]
}

run "rejects_concurrency_over_max" {
  command = plan

  variables {
    jobs = {
      "main" = {
        name                = "Example Job"
        max_concurrent_runs = 1001
        tasks = {
          "task" = {
            existing_cluster_id = "0123-456789-abcdef"
            notebook_task = {
              notebook_path = "/Repos/example/task"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.jobs]
}

run "rejects_negative_timeout" {
  command = plan

  variables {
    jobs = {
      "main" = {
        name            = "Example Job"
        timeout_seconds = -1
        tasks = {
          "task" = {
            existing_cluster_id = "0123-456789-abcdef"
            notebook_task = {
              notebook_path = "/Repos/example/task"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.jobs]
}

run "rejects_fractional_timeout" {
  command = plan

  variables {
    jobs = {
      "main" = {
        name            = "Example Job"
        timeout_seconds = 0.5
        tasks = {
          "task" = {
            existing_cluster_id = "0123-456789-abcdef"
            notebook_task = {
              notebook_path = "/Repos/example/task"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.jobs]
}

run "rejects_101_tasks" {
  command = plan

  variables {
    jobs = {
      "big" = {
        name = "Example 101 Tasks"
        tasks = {
          for i in range(101) : "task${i}" => {
            existing_cluster_id = "0123-456789-abcdef"
            notebook_task = {
              notebook_path = "/Repos/example/task${i}"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.jobs]
}

run "rejects_26_tags" {
  command = plan

  variables {
    jobs = {
      "tagged" = {
        name = "Example 26 Tags"
        tags = {
          for i in range(26) : "tag${i}" => "value${i}"
        }
        tasks = {
          "task" = {
            existing_cluster_id = "0123-456789-abcdef"
            notebook_task = {
              notebook_path = "/Repos/example/task"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.jobs]
}

run "rejects_blank_tag_key" {
  command = plan

  variables {
    jobs = {
      "tagged" = {
        name = "Example Blank Tag"
        tags = {
          " " = "value"
        }
        tasks = {
          "task" = {
            existing_cluster_id = "0123-456789-abcdef"
            notebook_task = {
              notebook_path = "/Repos/example/task"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.jobs]
}

run "rejects_null_tag_value" {
  command = plan

  variables {
    jobs = {
      "tagged" = {
        name = "Example Null Tag"
        tags = {
          key = null
        }
        tasks = {
          "task" = {
            existing_cluster_id = "0123-456789-abcdef"
            notebook_task = {
              notebook_path = "/Repos/example/task"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.jobs]
}
