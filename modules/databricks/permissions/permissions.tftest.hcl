mock_provider "databricks" {}

run "empty_map" {
  command = plan

  assert {
    condition     = length(output.permission_ids) == 0
    error_message = "an empty map must produce no outputs."
  }
}

run "valid_permissions" {
  command = plan

  variables {
    permissions = {
      "job" = {
        object_type = "job"
        object_id   = "12345"
        access_controls = {
          "owner" = {
            principal_type   = "service_principal"
            principal        = "11111111-2222-3333-4444-555555555555"
            permission_level = "is_owner"
          }
          "analyst" = {
            principal_type   = "USER"
            principal        = "analyst@example.com"
            permission_level = "CAN_VIEW"
          }
          "engineers" = {
            principal_type   = "GROUP"
            principal        = "example-engineers"
            permission_level = "CAN_MANAGE_RUN"
          }
          "managers" = {
            principal_type   = "group"
            principal        = "example-managers"
            permission_level = "CAN_MANAGE"
          }
        }
      }
      "cluster" = {
        object_type = "Cluster"
        object_id   = "0123-456789-abcdef"
        access_controls = {
          "analysts" = {
            principal_type   = "GROUP"
            principal        = "example-analysts"
            permission_level = "CAN_ATTACH_TO"
          }
          "restarter" = {
            principal_type   = "USER"
            principal        = "restarter@example.com"
            permission_level = "can_restart"
          }
          "managers" = {
            principal_type   = "GROUP"
            principal        = "example-managers"
            permission_level = "CAN_MANAGE"
          }
        }
      }
      "warehouse" = {
        object_type = "sql_warehouse"
        object_id   = "abcdef1234567890"
        access_controls = {
          "owner" = {
            principal_type   = "USER"
            principal        = "owner@example.com"
            permission_level = "IS_OWNER"
          }
          "analysts" = {
            principal_type   = "GROUP"
            principal        = "example-analysts"
            permission_level = "can_use"
          }
          "monitors" = {
            principal_type   = "GROUP"
            principal        = "example-monitors"
            permission_level = "CAN_MONITOR"
          }
          "managers" = {
            principal_type   = "GROUP"
            principal        = "example-managers"
            permission_level = "CAN_MANAGE"
          }
          "viewers" = {
            principal_type   = "GROUP"
            principal        = "example-viewers"
            permission_level = "can_view"
          }
        }
      }
    }
  }

  assert {
    condition     = length(output.permission_ids) == 3
    error_message = "expected three permission outputs."
  }

  assert {
    condition = (
      databricks_permissions.this["job"].job_id == "12345" &&
      databricks_permissions.this["job"].cluster_id == null &&
      databricks_permissions.this["job"].sql_endpoint_id == null &&
      databricks_permissions.this["cluster"].cluster_id == "0123-456789-abcdef" &&
      databricks_permissions.this["cluster"].job_id == null &&
      databricks_permissions.this["cluster"].sql_endpoint_id == null &&
      databricks_permissions.this["warehouse"].sql_endpoint_id == "abcdef1234567890" &&
      databricks_permissions.this["warehouse"].job_id == null &&
      databricks_permissions.this["warehouse"].cluster_id == null
    )
    error_message = "each permission target must select exactly one target ID attribute."
  }

  assert {
    condition = (
      length(databricks_permissions.this["job"].access_control) == 4 &&
      length(databricks_permissions.this["cluster"].access_control) == 3 &&
      length(databricks_permissions.this["warehouse"].access_control) == 5
    )
    error_message = "all twelve grants (4 job, 3 cluster, 5 warehouse) must be present."
  }

  assert {
    condition = (
      alltrue([
        for acl in databricks_permissions.this["job"].access_control :
        (
          acl.permission_level == "IS_OWNER" ? acl.service_principal_name == "11111111-2222-3333-4444-555555555555" && acl.user_name == null && acl.group_name == null :
          acl.permission_level == "CAN_VIEW" ? acl.user_name == "analyst@example.com" && acl.group_name == null && acl.service_principal_name == null :
          acl.permission_level == "CAN_MANAGE_RUN" ? acl.group_name == "example-engineers" && acl.user_name == null && acl.service_principal_name == null :
          acl.permission_level == "CAN_MANAGE" ? acl.group_name == "example-managers" && acl.user_name == null && acl.service_principal_name == null :
          false
        )
      ]) &&
      alltrue([
        for acl in databricks_permissions.this["cluster"].access_control :
        (
          acl.permission_level == "CAN_ATTACH_TO" ? acl.group_name == "example-analysts" && acl.user_name == null && acl.service_principal_name == null :
          acl.permission_level == "CAN_RESTART" ? acl.user_name == "restarter@example.com" && acl.group_name == null && acl.service_principal_name == null :
          acl.permission_level == "CAN_MANAGE" ? acl.group_name == "example-managers" && acl.user_name == null && acl.service_principal_name == null :
          false
        )
      ])
    )
    error_message = "job and cluster access_control entries must select the matching principal attribute and normalize permission levels."
  }

  assert {
    condition = alltrue([
      for acl in databricks_permissions.this["warehouse"].access_control :
      (
        acl.permission_level == "IS_OWNER" ? acl.user_name == "owner@example.com" && acl.group_name == null && acl.service_principal_name == null :
        acl.permission_level == "CAN_USE" ? acl.group_name == "example-analysts" && acl.user_name == null && acl.service_principal_name == null :
        acl.permission_level == "CAN_MONITOR" ? acl.group_name == "example-monitors" && acl.user_name == null && acl.service_principal_name == null :
        acl.permission_level == "CAN_MANAGE" ? acl.group_name == "example-managers" && acl.user_name == null && acl.service_principal_name == null :
        acl.permission_level == "CAN_VIEW" ? acl.group_name == "example-viewers" && acl.user_name == null && acl.service_principal_name == null :
        false
      )
    ])
    error_message = "warehouse access_control entries must cover all five levels and normalize lowercase can_use/can_view."
  }
}

run "valid_lowercase_warehouse_can_view" {
  command = plan

  variables {
    permissions = {
      "warehouse" = {
        object_type = "SQL_WAREHOUSE"
        object_id   = "Warehouse_1"
        access_controls = {
          "owner" = {
            principal_type   = "USER"
            principal        = "owner@example.com"
            permission_level = "IS_OWNER"
          }
          "viewers" = {
            principal_type   = "GROUP"
            principal        = "example-viewers"
            permission_level = "can_view"
          }
        }
      }
    }
  }

  assert {
    condition = (
      databricks_permissions.this["warehouse"].sql_endpoint_id == "Warehouse_1" &&
      length([for acl in databricks_permissions.this["warehouse"].access_control : acl if acl.permission_level == "CAN_VIEW" && acl.group_name == "example-viewers"]) == 1
    )
    error_message = "lowercase can_view must normalize to CAN_VIEW and forward the bare warehouse ID."
  }
}

run "rejects_blank_top_key" {
  command = plan

  variables {
    permissions = {
      " " = {
        object_type = "CLUSTER"
        object_id   = "cluster-1"
        access_controls = {
          "acl" = {
            principal_type   = "GROUP"
            principal        = "example-group"
            permission_level = "CAN_ATTACH_TO"
          }
        }
      }
    }
  }

  expect_failures = [var.permissions]
}

run "rejects_null_top_map" {
  command = plan

  variables {
    permissions = null
  }

  expect_failures = [var.permissions]
}

run "rejects_null_entry" {
  command = plan

  variables {
    permissions = {
      "main" = null
    }
  }

  expect_failures = [var.permissions]
}

run "rejects_unknown_object_type" {
  command = plan

  variables {
    permissions = {
      "main" = {
        object_type = "PIPELINE"
        object_id   = "pipeline-1"
        access_controls = {
          "acl" = {
            principal_type   = "GROUP"
            principal        = "example-group"
            permission_level = "CAN_VIEW"
          }
        }
      }
    }
  }

  expect_failures = [var.permissions]
}

run "rejects_blank_object_id" {
  command = plan

  variables {
    permissions = {
      "main" = {
        object_type = "JOB"
        object_id   = " "
        access_controls = {
          "owner" = {
            principal_type   = "USER"
            principal        = "owner@example.com"
            permission_level = "IS_OWNER"
          }
        }
      }
    }
  }

  expect_failures = [var.permissions]
}

run "rejects_whitespace_object_id" {
  command = plan

  variables {
    permissions = {
      "main" = {
        object_type = "JOB"
        object_id   = " 12345"
        access_controls = {
          "owner" = {
            principal_type   = "USER"
            principal        = "owner@example.com"
            permission_level = "IS_OWNER"
          }
        }
      }
    }
  }

  expect_failures = [var.permissions]
}

run "rejects_slash_object_id" {
  command = plan

  variables {
    permissions = {
      "main" = {
        object_type = "JOB"
        object_id   = "/jobs/12345"
        access_controls = {
          "owner" = {
            principal_type   = "USER"
            principal        = "owner@example.com"
            permission_level = "IS_OWNER"
          }
        }
      }
    }
  }

  expect_failures = [var.permissions]
}

run "rejects_prefixed_job_id" {
  command = plan

  variables {
    permissions = {
      "main" = {
        object_type = "JOB"
        object_id   = "job-12345"
        access_controls = {
          "owner" = {
            principal_type   = "USER"
            principal        = "owner@example.com"
            permission_level = "IS_OWNER"
          }
        }
      }
    }
  }

  expect_failures = [var.permissions]
}

run "rejects_nonnumeric_job_id" {
  command = plan

  variables {
    permissions = {
      "main" = {
        object_type = "JOB"
        object_id   = "abc"
        access_controls = {
          "owner" = {
            principal_type   = "USER"
            principal        = "owner@example.com"
            permission_level = "IS_OWNER"
          }
        }
      }
    }
  }

  expect_failures = [var.permissions]
}

run "rejects_leading_zero_job_id" {
  command = plan

  variables {
    permissions = {
      "main" = {
        object_type = "JOB"
        object_id   = "0123"
        access_controls = {
          "owner" = {
            principal_type   = "USER"
            principal        = "owner@example.com"
            permission_level = "IS_OWNER"
          }
        }
      }
    }
  }

  expect_failures = [var.permissions]
}

run "rejects_path_cluster_id" {
  command = plan

  variables {
    permissions = {
      "main" = {
        object_type = "CLUSTER"
        object_id   = "/clusters/0123-456789-abcdef"
        access_controls = {
          "acl" = {
            principal_type   = "GROUP"
            principal        = "example-group"
            permission_level = "CAN_ATTACH_TO"
          }
        }
      }
    }
  }

  expect_failures = [var.permissions]
}

run "rejects_path_warehouse_id" {
  command = plan

  variables {
    permissions = {
      "main" = {
        object_type = "SQL_WAREHOUSE"
        object_id   = "/sql/warehouses/abcdef1234567890"
        access_controls = {
          "owner" = {
            principal_type   = "USER"
            principal        = "owner@example.com"
            permission_level = "IS_OWNER"
          }
        }
      }
    }
  }

  expect_failures = [var.permissions]
}

run "rejects_duplicate_casefold_target" {
  command = plan

  variables {
    permissions = {
      "first" = {
        object_type = "sql_warehouse"
        object_id   = "abcdef1234567890"
        access_controls = {
          "owner" = {
            principal_type   = "USER"
            principal        = "owner@example.com"
            permission_level = "IS_OWNER"
          }
        }
      }
      "second" = {
        object_type = "SQL_WAREHOUSE"
        object_id   = "ABCDEF1234567890"
        access_controls = {
          "owner" = {
            principal_type   = "USER"
            principal        = "owner@example.com"
            permission_level = "IS_OWNER"
          }
        }
      }
    }
  }

  expect_failures = [var.permissions]
}

run "rejects_null_access_controls_map" {
  command = plan

  variables {
    permissions = {
      "main" = {
        object_type     = "CLUSTER"
        object_id       = "cluster-1"
        access_controls = null
      }
    }
  }

  expect_failures = [var.permissions]
}

run "rejects_empty_access_controls_map" {
  command = plan

  variables {
    permissions = {
      "main" = {
        object_type     = "CLUSTER"
        object_id       = "cluster-1"
        access_controls = {}
      }
    }
  }

  expect_failures = [var.permissions]
}

run "rejects_blank_acl_child_key" {
  command = plan

  variables {
    permissions = {
      "main" = {
        object_type = "CLUSTER"
        object_id   = "cluster-1"
        access_controls = {
          " " = {
            principal_type   = "GROUP"
            principal        = "example-group"
            permission_level = "CAN_ATTACH_TO"
          }
        }
      }
    }
  }

  expect_failures = [var.permissions]
}

run "rejects_null_acl_entry" {
  command = plan

  variables {
    permissions = {
      "main" = {
        object_type = "CLUSTER"
        object_id   = "cluster-1"
        access_controls = {
          "acl" = null
        }
      }
    }
  }

  expect_failures = [var.permissions]
}

run "rejects_invalid_principal_type" {
  command = plan

  variables {
    permissions = {
      "main" = {
        object_type = "CLUSTER"
        object_id   = "cluster-1"
        access_controls = {
          "acl" = {
            principal_type   = "ROBOT"
            principal        = "example-principal"
            permission_level = "CAN_ATTACH_TO"
          }
        }
      }
    }
  }

  expect_failures = [var.permissions]
}

run "rejects_blank_principal" {
  command = plan

  variables {
    permissions = {
      "main" = {
        object_type = "CLUSTER"
        object_id   = "cluster-1"
        access_controls = {
          "acl" = {
            principal_type   = "GROUP"
            principal        = " "
            permission_level = "CAN_ATTACH_TO"
          }
        }
      }
    }
  }

  expect_failures = [var.permissions]
}

run "rejects_admins_group" {
  command = plan

  variables {
    permissions = {
      "main" = {
        object_type = "CLUSTER"
        object_id   = "cluster-1"
        access_controls = {
          "acl" = {
            principal_type   = "group"
            principal        = " AdminS "
            permission_level = "CAN_MANAGE"
          }
        }
      }
    }
  }

  expect_failures = [var.permissions]
}

run "rejects_duplicate_casefold_principal" {
  command = plan

  variables {
    permissions = {
      "main" = {
        object_type = "CLUSTER"
        object_id   = "cluster-1"
        access_controls = {
          "first" = {
            principal_type   = "USER"
            principal        = "User@Example.com"
            permission_level = "CAN_ATTACH_TO"
          }
          "second" = {
            principal_type   = "user"
            principal        = " user@example.com "
            permission_level = "CAN_RESTART"
          }
        }
      }
    }
  }

  expect_failures = [var.permissions]
}

run "rejects_invalid_cluster_level" {
  command = plan

  variables {
    permissions = {
      "main" = {
        object_type = "CLUSTER"
        object_id   = "cluster-1"
        access_controls = {
          "acl" = {
            principal_type   = "GROUP"
            principal        = "example-group"
            permission_level = "CAN_VIEW"
          }
        }
      }
    }
  }

  expect_failures = [var.permissions]
}

run "rejects_invalid_warehouse_level" {
  command = plan

  variables {
    permissions = {
      "main" = {
        object_type = "SQL_WAREHOUSE"
        object_id   = "abcdef1234567890"
        access_controls = {
          "owner" = {
            principal_type   = "USER"
            principal        = "owner@example.com"
            permission_level = "IS_OWNER"
          }
          "acl" = {
            principal_type   = "GROUP"
            principal        = "example-group"
            permission_level = "CAN_MANAGE_RUN"
          }
        }
      }
    }
  }

  expect_failures = [var.permissions]
}

run "rejects_missing_job_owner" {
  command = plan

  variables {
    permissions = {
      "main" = {
        object_type = "JOB"
        object_id   = "12345"
        access_controls = {
          "acl" = {
            principal_type   = "GROUP"
            principal        = "example-group"
            permission_level = "CAN_VIEW"
          }
        }
      }
    }
  }

  expect_failures = [var.permissions]
}

run "rejects_two_job_owners" {
  command = plan

  variables {
    permissions = {
      "main" = {
        object_type = "JOB"
        object_id   = "12345"
        access_controls = {
          "owner1" = {
            principal_type   = "USER"
            principal        = "owner1@example.com"
            permission_level = "IS_OWNER"
          }
          "owner2" = {
            principal_type   = "SERVICE_PRINCIPAL"
            principal        = "11111111-2222-3333-4444-555555555555"
            permission_level = "IS_OWNER"
          }
        }
      }
    }
  }

  expect_failures = [var.permissions]
}

run "rejects_group_owner_job" {
  command = plan

  variables {
    permissions = {
      "main" = {
        object_type = "JOB"
        object_id   = "12345"
        access_controls = {
          "owner" = {
            principal_type   = "GROUP"
            principal        = "example-group"
            permission_level = "IS_OWNER"
          }
        }
      }
    }
  }

  expect_failures = [var.permissions]
}

run "rejects_missing_warehouse_owner" {
  command = plan

  variables {
    permissions = {
      "main" = {
        object_type = "SQL_WAREHOUSE"
        object_id   = "abcdef1234567890"
        access_controls = {
          "acl" = {
            principal_type   = "GROUP"
            principal        = "example-group"
            permission_level = "CAN_USE"
          }
        }
      }
    }
  }

  expect_failures = [var.permissions]
}

run "rejects_two_warehouse_owners" {
  command = plan

  variables {
    permissions = {
      "main" = {
        object_type = "SQL_WAREHOUSE"
        object_id   = "abcdef1234567890"
        access_controls = {
          "owner1" = {
            principal_type   = "USER"
            principal        = "owner1@example.com"
            permission_level = "IS_OWNER"
          }
          "owner2" = {
            principal_type   = "SERVICE_PRINCIPAL"
            principal        = "11111111-2222-3333-4444-555555555555"
            permission_level = "IS_OWNER"
          }
        }
      }
    }
  }

  expect_failures = [var.permissions]
}

run "rejects_group_owner_warehouse" {
  command = plan

  variables {
    permissions = {
      "main" = {
        object_type = "SQL_WAREHOUSE"
        object_id   = "abcdef1234567890"
        access_controls = {
          "owner" = {
            principal_type   = "GROUP"
            principal        = "example-group"
            permission_level = "IS_OWNER"
          }
        }
      }
    }
  }

  expect_failures = [var.permissions]
}

run "rejects_cluster_owner" {
  command = plan

  variables {
    permissions = {
      "main" = {
        object_type = "CLUSTER"
        object_id   = "cluster-1"
        access_controls = {
          "owner" = {
            principal_type   = "USER"
            principal        = "owner@example.com"
            permission_level = "IS_OWNER"
          }
        }
      }
    }
  }

  expect_failures = [var.permissions]
}
