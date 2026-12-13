mock_provider "aws" {}

run "empty" {
  command = plan

  variables {
    task_definitions = {}
  }

  assert {
    condition     = length(output.task_definition_arns) == 0 && length(output.task_definition_arns_without_revision) == 0
    error_message = "an empty input must plan no task definitions"
  }

  assert {
    condition     = length(output.task_definition_revisions) == 0 && length(output.task_definition_families) == 0
    error_message = "an empty input must produce empty revision and family outputs"
  }
}

run "valid_fargate" {
  command = plan

  variables {
    task_definitions = {
      "reports" = {
        family = "example-reports"
        container_definitions = jsonencode([
          {
            name  = "reports"
            image = "example.ecr/reports:1.0.0"
          }
        ])
        cpu    = 512
        memory = 1024
        tags   = { Environment = "test" }
      }
    }
  }

  assert {
    condition     = length(aws_ecs_task_definition.task_definition) == 1
    error_message = "one entry must plan one task definition"
  }

  assert {
    condition     = aws_ecs_task_definition.task_definition["reports"].family == "example-reports"
    error_message = "the family must pass through"
  }

  assert {
    condition     = aws_ecs_task_definition.task_definition["reports"].network_mode == "awsvpc"
    error_message = "network_mode must default to awsvpc"
  }

  assert {
    condition     = length(aws_ecs_task_definition.task_definition["reports"].tags) == 2
    error_message = "tags must include the caller tags plus the Name tag"
  }

  assert {
    condition     = length(output.task_definition_arns) == 1 && length(output.task_definition_arns_without_revision) == 1 && length(output.task_definition_revisions) == 1 && length(output.task_definition_families) == 1
    error_message = "all outputs must be keyed identically to the input"
  }
}

run "valid_ec2_docker_volume" {
  command = plan

  variables {
    task_definitions = {
      "batch" = {
        family                   = "example-batch"
        network_mode             = "bridge"
        requires_compatibilities = ["EC2"]
        container_definitions = jsonencode([
          {
            name  = "batch"
            image = "example.ecr/batch:1.0.0"
          }
        ])

        volumes = {
          "cache" = {
            name = "cache"

            docker_volume_configuration = {
              driver = "local"
              scope  = "shared"
              labels = { purpose = "cache" }
            }
          }
        }
      }
    }
  }

  assert {
    condition     = aws_ecs_task_definition.task_definition["batch"].volume != null
    error_message = "the volume block must be planned"
  }

  assert {
    condition     = one([for v in aws_ecs_task_definition.task_definition["batch"].volume : v.docker_volume_configuration[0].scope if v.name == "cache"]) == "shared"
    error_message = "the Docker volume scope must pass through"
  }

  assert {
    condition     = one([for v in aws_ecs_task_definition.task_definition["batch"].volume : length(v.docker_volume_configuration[0].labels) if v.name == "cache"]) == 1
    error_message = "Docker volume labels must pass through"
  }
}

run "valid_windows_ec2_volumes" {
  command = plan

  variables {
    task_definitions = {
      "windows" = {
        family                   = "example-windows"
        network_mode             = "bridge"
        requires_compatibilities = ["EC2"]
        runtime_platform = {
          cpu_architecture        = "X86_64"
          operating_system_family = "WINDOWS_SERVER_2022_FULL"
        }
        container_definitions = jsonencode([
          {
            name  = "app"
            image = "example.ecr/app:1.0.0"
          }
        ])

        volumes = {
          "cache" = {
            name = "cache"
            docker_volume_configuration = {
              scope = "task"
            }
          }

          "shares" = {
            name = "shares"
            fsx_windows_file_server_volume_configuration = {
              file_system_id = "fs-0fedcba9876543210"
              root_directory = "share"
              authorization_config = {
                credentials_parameter = "arn:aws:secretsmanager:eu-west-1:123456789012:secret:fsx-credentials"
                domain                = "example.internal"
              }
            }
          }

          "scratch" = {
            name = "scratch"
          }
        }
      }
    }
  }

  assert {
    condition     = length(aws_ecs_task_definition.task_definition["windows"].volume) == 3
    error_message = "every volume entry must be planned"
  }

  assert {
    condition     = one([for v in aws_ecs_task_definition.task_definition["windows"].volume : v.fsx_windows_file_server_volume_configuration[0].authorization_config[0].domain if v.name == "shares"]) == "example.internal"
    error_message = "the FSx authorization domain must pass through"
  }

  assert {
    condition     = one([for v in aws_ecs_task_definition.task_definition["windows"].volume : v.docker_volume_configuration[0].scope if v.name == "cache"]) == "task"
    error_message = "the Docker volume scope must pass through"
  }

  assert {
    condition     = aws_ecs_task_definition.task_definition["windows"].runtime_platform[0].operating_system_family == "WINDOWS_SERVER_2022_FULL"
    error_message = "the runtime platform must pass through"
  }
}

run "valid_fargate_efs_s3files" {
  command = plan

  variables {
    task_definitions = {
      "reports" = {
        family                = "example-reports"
        container_definitions = jsonencode([{ name = "reports", image = "example.ecr/reports:1.0.0" }])
        cpu                   = 512
        memory                = 1024
        ephemeral_storage     = { size_in_gib = 50 }

        volumes = {
          "data" = {
            name = "data"
            efs_volume_configuration = {
              file_system_id          = "fs-0123456789abcdef0"
              transit_encryption      = "ENABLED"
              transit_encryption_port = 2049
              authorization_config = {
                access_point_id = "fsap-0123456789abcdef0"
                iam             = "ENABLED"
              }
            }
          }

          "files" = {
            name = "files"
            s3files_volume_configuration = {
              file_system_arn         = "arn:aws:s3files:eu-west-1:123456789012:file-system/fs-0123456789abcdef0"
              access_point_arn        = "arn:aws:s3files:eu-west-1:123456789012:file-system/fs-0123456789abcdef0/access-point/fsap-0123456789abcdef0"
              root_directory          = "/"
              transit_encryption_port = 2030
            }
          }
        }
      }
    }
  }

  assert {
    condition     = aws_ecs_task_definition.task_definition["reports"].ephemeral_storage[0].size_in_gib == 50
    error_message = "the ephemeral storage size must pass through"
  }

  assert {
    condition     = one([for v in aws_ecs_task_definition.task_definition["reports"].volume : v.efs_volume_configuration[0].transit_encryption_port if v.name == "data"]) == 2049
    error_message = "the EFS transit encryption port must pass through"
  }

  assert {
    condition     = one([for v in aws_ecs_task_definition.task_definition["reports"].volume : v.s3files_volume_configuration[0].transit_encryption_port if v.name == "files"]) == 2030
    error_message = "the S3 Files transit encryption port must pass through"
  }

  assert {
    condition     = one([for v in aws_ecs_task_definition.task_definition["reports"].volume : v.s3files_volume_configuration[0].root_directory if v.name == "files"]) == "/"
    error_message = "the S3 Files root directory must pass through"
  }
}

run "reject_fargate_with_bridge_network" {
  command = plan

  variables {
    task_definitions = {
      "bad" = {
        family                   = "example-bad"
        network_mode             = "bridge"
        requires_compatibilities = ["FARGATE"]
        cpu                      = 256
        memory                   = 512
        container_definitions    = jsonencode([{ name = "app", image = "example:1" }])
      }
    }
  }

  expect_failures = [var.task_definitions]
}

run "reject_bad_family" {
  command = plan

  variables {
    task_definitions = {
      "bad" = {
        family                   = "example.reports"
        network_mode             = "bridge"
        requires_compatibilities = ["EC2"]
        container_definitions    = jsonencode([{ name = "reports", image = "example:1" }])
      }
    }
  }

  expect_failures = [var.task_definitions]
}

run "reject_bad_network_mode" {
  command = plan

  variables {
    task_definitions = {
      "bad" = {
        family                   = "example"
        network_mode             = "overlay"
        requires_compatibilities = ["EC2"]
        container_definitions    = jsonencode([{ name = "app", image = "example:1" }])
      }
    }
  }

  expect_failures = [var.task_definitions]
}

run "reject_bad_requires_compatibilities" {
  command = plan

  variables {
    task_definitions = {
      "bad" = {
        family                   = "example"
        requires_compatibilities = ["LAMBDA"]
        container_definitions    = jsonencode([{ name = "app", image = "example:1" }])
      }
    }
  }

  expect_failures = [var.task_definitions]
}

run "reject_invalid_json" {
  command = plan

  variables {
    task_definitions = {
      "bad" = {
        family                   = "example"
        network_mode             = "bridge"
        requires_compatibilities = ["EC2"]
        container_definitions    = "not-json"
      }
    }
  }

  expect_failures = [var.task_definitions]
}

run "reject_empty_container_list" {
  command = plan

  variables {
    task_definitions = {
      "bad" = {
        family                   = "example"
        network_mode             = "bridge"
        requires_compatibilities = ["EC2"]
        container_definitions    = "[]"
      }
    }
  }

  expect_failures = [var.task_definitions]
}

run "reject_container_without_image" {
  command = plan

  variables {
    task_definitions = {
      "bad" = {
        family                   = "example"
        network_mode             = "bridge"
        requires_compatibilities = ["EC2"]
        container_definitions    = jsonencode([{ name = "app", image = "" }])
      }
    }
  }

  expect_failures = [var.task_definitions]
}

run "reject_fargate_without_cpu_memory" {
  command = plan

  variables {
    task_definitions = {
      "bad" = {
        family                = "example"
        container_definitions = jsonencode([{ name = "app", image = "example:1" }])
      }
    }
  }

  expect_failures = [var.task_definitions]
}

run "reject_ephemeral_storage_out_of_range" {
  command = plan

  variables {
    task_definitions = {
      "bad" = {
        family                = "example"
        cpu                   = 512
        memory                = 1024
        container_definitions = jsonencode([{ name = "app", image = "example:1" }])
        ephemeral_storage     = { size_in_gib = 20 }
      }
    }
  }

  expect_failures = [var.task_definitions]
}

run "reject_bad_volume_name" {
  command = plan

  variables {
    task_definitions = {
      "bad" = {
        family                   = "example"
        network_mode             = "bridge"
        requires_compatibilities = ["EC2"]
        container_definitions    = jsonencode([{ name = "app", image = "example:1" }])
        volumes = {
          "bad" = {
            name      = "data.volume"
            host_path = "/data"
          }
        }
      }
    }
  }

  expect_failures = [var.task_definitions]
}

run "reject_two_backends_on_one_volume" {
  command = plan

  variables {
    task_definitions = {
      "bad" = {
        family                   = "example"
        network_mode             = "bridge"
        requires_compatibilities = ["EC2"]
        container_definitions    = jsonencode([{ name = "app", image = "example:1" }])
        volumes = {
          "bad" = {
            name      = "data"
            host_path = "/data"
            efs_volume_configuration = {
              file_system_id = "fs-0123456789abcdef0"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.task_definitions]
}

run "reject_two_launch_volumes" {
  command = plan

  variables {
    task_definitions = {
      "bad" = {
        family                   = "example"
        network_mode             = "bridge"
        requires_compatibilities = ["EC2"]
        container_definitions    = jsonencode([{ name = "app", image = "example:1" }])
        volumes = {
          "one" = {
            name                = "one"
            configure_at_launch = true
          }
          "two" = {
            name                = "two"
            configure_at_launch = true
          }
        }
      }
    }
  }

  expect_failures = [var.task_definitions]
}

run "reject_bad_docker_scope" {
  command = plan

  variables {
    task_definitions = {
      "bad" = {
        family                   = "example"
        network_mode             = "bridge"
        requires_compatibilities = ["EC2"]
        container_definitions    = jsonencode([{ name = "app", image = "example:1" }])
        volumes = {
          "cache" = {
            name = "cache"
            docker_volume_configuration = {
              scope = "host"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.task_definitions]
}

run "reject_efs_auth_without_encryption" {
  command = plan

  variables {
    task_definitions = {
      "bad" = {
        family                   = "example"
        network_mode             = "bridge"
        requires_compatibilities = ["EC2"]
        container_definitions    = jsonencode([{ name = "app", image = "example:1" }])
        volumes = {
          "data" = {
            name = "data"
            efs_volume_configuration = {
              file_system_id = "fs-0123456789abcdef0"
              authorization_config = {
                access_point_id = "fsap-0123456789abcdef0"
              }
            }
          }
        }
      }
    }
  }

  expect_failures = [var.task_definitions]
}

run "reject_s3files_access_point_with_subdirectory" {
  command = plan

  variables {
    task_definitions = {
      "bad" = {
        family                   = "example"
        network_mode             = "bridge"
        requires_compatibilities = ["EC2"]
        container_definitions    = jsonencode([{ name = "app", image = "example:1" }])
        volumes = {
          "files" = {
            name = "files"
            s3files_volume_configuration = {
              file_system_arn  = "arn:aws:s3files:eu-west-1:123456789012:file-system/fs-0123456789abcdef0"
              access_point_arn = "arn:aws:s3files:eu-west-1:123456789012:file-system/fs-0123456789abcdef0/access-point/fsap-0123456789abcdef0"
              root_directory   = "/data"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.task_definitions]
}

run "reject_bad_cpu_architecture" {
  command = plan

  variables {
    task_definitions = {
      "bad" = {
        family                   = "example"
        network_mode             = "bridge"
        requires_compatibilities = ["EC2"]
        container_definitions    = jsonencode([{ name = "app", image = "example:1" }])
        runtime_platform = {
          cpu_architecture = "x86_64"
        }
      }
    }
  }

  expect_failures = [var.task_definitions]
}

run "reject_json_object" {
  command = plan

  variables {
    task_definitions = {
      "bad" = {
        family                   = "example"
        network_mode             = "bridge"
        requires_compatibilities = ["EC2"]
        container_definitions    = jsonencode({ app = { name = "app", image = "example:1" } })
      }
    }
  }

  expect_failures = [var.task_definitions]
}

run "reject_json_scalar" {
  command = plan

  variables {
    task_definitions = {
      "bad" = {
        family                   = "example"
        network_mode             = "bridge"
        requires_compatibilities = ["EC2"]
        container_definitions    = jsonencode("app")
      }
    }
  }

  expect_failures = [var.task_definitions]
}

run "reject_efs_access_point_with_subdirectory" {
  command = plan

  variables {
    task_definitions = {
      "bad" = {
        family                   = "example"
        network_mode             = "bridge"
        requires_compatibilities = ["EC2"]
        container_definitions    = jsonencode([{ name = "app", image = "example:1" }])
        volumes = {
          "data" = {
            name = "data"
            efs_volume_configuration = {
              file_system_id     = "fs-0123456789abcdef0"
              root_directory     = "/data"
              transit_encryption = "ENABLED"
              authorization_config = {
                access_point_id = "fsap-0123456789abcdef0"
              }
            }
          }
        }
      }
    }
  }

  expect_failures = [var.task_definitions]
}

run "reject_launch_volume_with_static_backend" {
  command = plan

  variables {
    task_definitions = {
      "bad" = {
        family                   = "example"
        network_mode             = "bridge"
        requires_compatibilities = ["EC2"]
        container_definitions    = jsonencode([{ name = "app", image = "example:1" }])
        volumes = {
          "data" = {
            name                = "data"
            configure_at_launch = true
            efs_volume_configuration = {
              file_system_id = "fs-0123456789abcdef0"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.task_definitions]
}
