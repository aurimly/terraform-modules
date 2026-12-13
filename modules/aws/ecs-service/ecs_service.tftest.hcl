mock_provider "aws" {}

run "empty" {
  command = plan

  variables {
    services = {}
  }

  assert {
    condition     = length(output.service_arns) == 0 && length(output.service_names) == 0 && length(output.task_definition_arns) == 0
    error_message = "an empty input must plan no services and produce empty outputs"
  }
}

run "managed_default" {
  command = plan

  variables {
    services = {
      "web" = {
        name    = "example-web"
        cluster = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
        task_definition = {
          family                = "example-web"
          container_definitions = jsonencode([{ name = "web", image = "example.ecr/web:1.0.0" }])
          cpu                   = 256
          memory                = 512
        }
        desired_count = 2
        network_configuration = {
          subnets = ["subnet-0123456789abcdef0"]
        }
        tags = { Environment = "test" }
      }
    }
  }

  assert {
    condition     = length(aws_ecs_service.service) == 1 && length(aws_ecs_service.external) == 0
    error_message = "managed services must land on the existing aws_ecs_service.service address only"
  }

  assert {
    condition     = aws_ecs_service.service["web"].desired_count == 2
    error_message = "desired_count must pass through for managed services"
  }

  assert {
    condition     = length(aws_ecs_task_definition.task_definition) == 1
    error_message = "each service entry must plan one task definition"
  }

  assert {
    condition     = length(output.service_arns) == 1 && length(output.service_names) == 1 && length(output.task_definition_arns) == 1
    error_message = "outputs must be keyed identically to the input"
  }

  assert {
    condition     = keys(output.service_arns) == [for k in keys(var.services) : k] && keys(output.task_definition_arns) == [for k in keys(var.services) : k]
    error_message = "output keys must match the input keys exactly"
  }
}

run "managed_propagation" {
  command = plan

  variables {
    services = {
      "web" = {
        name                               = "example-web"
        cluster                            = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
        launch_type                        = "EC2"
        propagate_tags                     = "TASK_DEFINITION"
        desired_count                      = 4
        deployment_maximum_percent         = 150
        deployment_minimum_healthy_percent = 50
        task_definition = {
          family                   = "example-web"
          container_definitions    = jsonencode([{ name = "web", image = "example.ecr/web:1.0.0" }])
          network_mode             = "bridge"
          requires_compatibilities = ["EC2"]
        }
        deployment_circuit_breaker = {
          enable   = true
          rollback = true
        }
        health_check_grace_period_seconds = 30
        tags                              = { Environment = "test" }
      }
    }
  }

  assert {
    condition     = aws_ecs_service.service["web"].launch_type == "EC2"
    error_message = "launch_type must pass through to the service"
  }

  assert {
    condition     = aws_ecs_service.service["web"].propagate_tags == "TASK_DEFINITION"
    error_message = "propagate_tags must pass through to the service"
  }

  assert {
    condition     = aws_ecs_service.service["web"].deployment_maximum_percent == 150 && aws_ecs_service.service["web"].deployment_minimum_healthy_percent == 50
    error_message = "deployment percentages must pass through to the service"
  }

  assert {
    condition     = length(aws_ecs_service.service["web"].deployment_circuit_breaker) == 1 && aws_ecs_service.service["web"].deployment_circuit_breaker[0].rollback
    error_message = "the deployment circuit breaker must pass through"
  }

  assert {
    condition     = aws_ecs_service.service["web"].health_check_grace_period_seconds == 30
    error_message = "the health check grace period must pass through"
  }
}

run "external_count_mode" {
  command = plan

  variables {
    services = {
      "web" = {
        name               = "example-web"
        cluster            = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
        desired_count_mode = "external"
        desired_count      = 3
        task_definition = {
          family                = "example-web"
          container_definitions = jsonencode([{ name = "web", image = "example.ecr/web:1.0.0" }])
          cpu                   = 256
          memory                = 512
        }
        network_configuration = {
          subnets = ["subnet-0123456789abcdef0"]
        }
      }
    }
  }

  assert {
    condition     = length(aws_ecs_service.external) == 1 && length(aws_ecs_service.service) == 0
    error_message = "external services must land on the aws_ecs_service.external address only"
  }

  assert {
    condition     = aws_ecs_service.external["web"].desired_count == 3
    error_message = "the initial desired_count must still be seeded for external services"
  }

  assert {
    condition     = length(output.service_arns) == 1 && length(output.service_names) == 1
    error_message = "outputs must merge both service resources"
  }
}

run "external_connect_and_registries" {
  command = plan

  variables {
    services = {
      "api" = {
        name               = "example-api"
        cluster            = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
        desired_count_mode = "external"
        task_definition = {
          family = "example-api"
          container_definitions = jsonencode([
            {
              name  = "api"
              image = "example.ecr/api:1.0.0"
              portMappings = [
                { name = "http", containerPort = 8080, protocol = "tcp" }
              ]
            }
          ])
          cpu    = 256
          memory = 512
        }
        network_configuration = {
          subnets = ["subnet-0123456789abcdef0"]
        }
        service_registries = {
          registry_arn = "arn:aws:servicediscovery:eu-west-1:123456789012:service/srv-0123456789abcdef0"
          port         = 8080
        }
        service_connect_configuration = {
          enabled = true
          services = {
            "http" = {
              port_name    = "http"
              client_alias = { port = 8080 }
            }
          }
        }
      }
    }
  }

  assert {
    condition     = length(aws_ecs_service.external["api"].service_registries) == 1 && aws_ecs_service.external["api"].service_registries[0].port == 8080
    error_message = "the port-only registry form must be planned on the external resource"
  }

  assert {
    condition     = length(aws_ecs_service.external["api"].service_connect_configuration) == 1 && length(aws_ecs_service.external["api"].service_connect_configuration[0].service) == 1
    error_message = "Service Connect must be planned on the external resource"
  }

  assert {
    condition     = aws_ecs_service.external["api"].service_connect_configuration[0].service[0].client_alias[0].port == 8080
    error_message = "the required client alias must be planned"
  }
}

run "mixed_count_modes" {
  command = plan

  variables {
    services = {
      "managed" = {
        name               = "example-managed"
        cluster            = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
        desired_count_mode = "managed"
        task_definition = {
          family                = "example-managed"
          container_definitions = jsonencode([{ name = "app", image = "example.ecr/app:1.0.0" }])
          cpu                   = 256
          memory                = 512
        }
        network_configuration = {
          subnets = ["subnet-0123456789abcdef0"]
        }
      }
      "external" = {
        name               = "example-external"
        cluster            = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
        desired_count_mode = "external"
        task_definition = {
          family                = "example-external"
          container_definitions = jsonencode([{ name = "app", image = "example.ecr/app:1.0.0" }])
          cpu                   = 256
          memory                = 512
        }
        network_configuration = {
          subnets = ["subnet-0123456789abcdef0"]
        }
      }
    }
  }

  assert {
    condition     = length(aws_ecs_service.service) == 1 && length(aws_ecs_service.external) == 1
    error_message = "each service key must land on the resource for its count mode"
  }

  assert {
    condition     = length(aws_ecs_task_definition.task_definition) == 2
    error_message = "task definitions are planned for both count modes"
  }

  assert {
    condition     = length(output.service_arns) == 2 && length(output.service_names) == 2
    error_message = "merged outputs must include both modes"
  }

  assert {
    condition     = keys(output.service_arns) == [for k in keys(var.services) : k] && keys(output.service_names) == [for k in keys(var.services) : k] && keys(output.task_definition_arns) == [for k in keys(var.services) : k]
    error_message = "merged output keys must match the input keys exactly"
  }
}

run "service_connect_and_registries" {
  command = plan

  variables {
    services = {
      "api" = {
        name    = "example-api"
        cluster = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
        task_definition = {
          family = "example-api"
          container_definitions = jsonencode([
            {
              name  = "api"
              image = "example.ecr/api:1.0.0"
              portMappings = [
                { name = "http", containerPort = 8080, protocol = "tcp" }
              ]
            }
          ])
          cpu    = 256
          memory = 512
        }
        network_configuration = {
          subnets = ["subnet-0123456789abcdef0"]
        }
        service_registries = {
          registry_arn   = "arn:aws:servicediscovery:eu-west-1:123456789012:service/srv-0123456789abcdef0"
          container_name = "api"
          container_port = 8080
        }
        service_connect_configuration = {
          enabled   = true
          namespace = "example-connect"
          log_configuration = {
            log_driver = "awslogs"
            options = {
              awslogs-group = "/ecs/service-connect"
            }
            secret_options = {
              "token" = {
                name       = "API_TOKEN"
                value_from = "arn:aws:secretsmanager:eu-west-1:123456789012:secret:api-token"
              }
            }
          }
          services = {
            "http" = {
              port_name      = "http"
              discovery_name = "api"
              client_alias = {
                port     = 8080
                dns_name = "api.internal"
              }
            }
          }
        }
      }
    }
  }

  assert {
    condition     = length(aws_ecs_service.service["api"].service_registries) == 1
    error_message = "the Cloud Map registry must be planned"
  }

  assert {
    condition     = aws_ecs_service.service["api"].service_registries[0].registry_arn == "arn:aws:servicediscovery:eu-west-1:123456789012:service/srv-0123456789abcdef0"
    error_message = "the registry ARN must pass through"
  }

  assert {
    condition     = length(aws_ecs_service.service["api"].service_connect_configuration) == 1 && aws_ecs_service.service["api"].service_connect_configuration[0].enabled
    error_message = "the Service Connect configuration must be planned and enabled"
  }

  assert {
    condition     = aws_ecs_service.service["api"].service_connect_configuration[0].namespace == "example-connect"
    error_message = "the Service Connect namespace must pass through"
  }

  assert {
    condition     = length(aws_ecs_service.service["api"].service_connect_configuration[0].service) == 1
    error_message = "the Service Connect service entry must be planned"
  }

  assert {
    condition     = length(aws_ecs_service.service["api"].service_connect_configuration[0].log_configuration[0].secret_option) == 1
    error_message = "the Service Connect log secret must be planned"
  }

  assert {
    condition     = aws_ecs_service.service["api"].service_connect_configuration[0].service[0].client_alias[0].port == 8080
    error_message = "the client alias port must pass through"
  }
}

run "service_connect_disabled" {
  command = plan

  variables {
    services = {
      "api" = {
        name    = "example-api"
        cluster = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
        task_definition = {
          family                = "example-api"
          container_definitions = jsonencode([{ name = "api", image = "example.ecr/api:1.0.0" }])
          cpu                   = 256
          memory                = 512
        }
        network_configuration = {
          subnets = ["subnet-0123456789abcdef0"]
        }
        service_connect_configuration = {
          enabled = false
        }
      }
    }
  }

  assert {
    condition     = length(aws_ecs_service.service["api"].service_connect_configuration) == 1 && aws_ecs_service.service["api"].service_connect_configuration[0].enabled == false
    error_message = "a disabled Service Connect configuration must still be planned"
  }

  assert {
    condition     = length(aws_ecs_service.service["api"].service_connect_configuration[0].service) == 0
    error_message = "disabled Service Connect must plan no service entries"
  }
}

run "reject_unknown_count_mode" {
  command = plan

  variables {
    services = {
      "bad" = {
        name               = "example-bad"
        cluster            = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
        desired_count_mode = "autoscaled"
        task_definition = {
          family                = "example-bad"
          container_definitions = jsonencode([{ name = "app", image = "example.ecr/app:1.0.0" }])
          cpu                   = 256
          memory                = 512
        }
        network_configuration = {
          subnets = ["subnet-0123456789abcdef0"]
        }
      }
    }
  }

  expect_failures = [var.services]
}

run "reject_awsvpc_without_subnets" {
  command = plan

  variables {
    services = {
      "bad" = {
        name    = "example-bad"
        cluster = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
        task_definition = {
          family                = "example-bad"
          container_definitions = jsonencode([{ name = "app", image = "example.ecr/app:1.0.0" }])
          cpu                   = 256
          memory                = 512
        }
      }
    }
  }

  expect_failures = [var.services]
}

run "reject_network_configuration_on_bridge" {
  command = plan

  variables {
    services = {
      "bad" = {
        name    = "example-bad"
        cluster = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
        task_definition = {
          family                   = "example-bad"
          container_definitions    = jsonencode([{ name = "app", image = "example.ecr/app:1.0.0" }])
          network_mode             = "bridge"
          requires_compatibilities = ["EC2"]
        }
        network_configuration = {
          subnets = ["subnet-0123456789abcdef0"]
        }
      }
    }
  }

  expect_failures = [var.services]
}

run "reject_unknown_load_balancer_container" {
  command = plan

  variables {
    services = {
      "bad" = {
        name    = "example-bad"
        cluster = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
        task_definition = {
          family                = "example-bad"
          container_definitions = jsonencode([{ name = "app", image = "example.ecr/app:1.0.0" }])
          cpu                   = 256
          memory                = 512
        }
        network_configuration = {
          subnets = ["subnet-0123456789abcdef0"]
        }
        load_balancers = {
          "http" = {
            target_group_arn = "arn:aws:elasticloadbalancing:eu-west-1:123456789012:targetgroup/example/0123456789abcdef"
            container_name   = "missing"
            container_port   = 8080
          }
        }
      }
    }
  }

  expect_failures = [var.services]
}

run "reject_rollback_without_breaker" {
  command = plan

  variables {
    services = {
      "bad" = {
        name    = "example-bad"
        cluster = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
        task_definition = {
          family                = "example-bad"
          container_definitions = jsonencode([{ name = "app", image = "example.ecr/app:1.0.0" }])
          cpu                   = 256
          memory                = 512
        }
        network_configuration = {
          subnets = ["subnet-0123456789abcdef0"]
        }
        deployment_circuit_breaker = {
          enable   = false
          rollback = true
        }
      }
    }
  }

  expect_failures = [var.services]
}

run "reject_blank_registry_arn" {
  command = plan

  variables {
    services = {
      "bad" = {
        name    = "example-bad"
        cluster = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
        task_definition = {
          family                = "example-bad"
          container_definitions = jsonencode([{ name = "app", image = "example.ecr/app:1.0.0" }])
          cpu                   = 256
          memory                = 512
        }
        network_configuration = {
          subnets = ["subnet-0123456789abcdef0"]
        }
        service_registries = {
          registry_arn = " "
        }
      }
    }
  }

  expect_failures = [var.services]
}

run "reject_unpaired_registry_container" {
  command = plan

  variables {
    services = {
      "bad" = {
        name    = "example-bad"
        cluster = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
        task_definition = {
          family                = "example-bad"
          container_definitions = jsonencode([{ name = "app", image = "example.ecr/app:1.0.0" }])
          cpu                   = 256
          memory                = 512
        }
        network_configuration = {
          subnets = ["subnet-0123456789abcdef0"]
        }
        service_registries = {
          registry_arn   = "arn:aws:servicediscovery:eu-west-1:123456789012:service/srv-0123456789abcdef0"
          container_name = "app"
        }
      }
    }
  }

  expect_failures = [var.services]
}

run "reject_registry_port_out_of_range" {
  command = plan

  variables {
    services = {
      "bad" = {
        name    = "example-bad"
        cluster = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
        task_definition = {
          family                = "example-bad"
          container_definitions = jsonencode([{ name = "app", image = "example.ecr/app:1.0.0" }])
          cpu                   = 256
          memory                = 512
        }
        network_configuration = {
          subnets = ["subnet-0123456789abcdef0"]
        }
        service_registries = {
          registry_arn   = "arn:aws:servicediscovery:eu-west-1:123456789012:service/srv-0123456789abcdef0"
          container_name = "app"
          container_port = 70000
        }
      }
    }
  }

  expect_failures = [var.services]
}

run "reject_disabled_connect_with_services" {
  command = plan

  variables {
    services = {
      "bad" = {
        name    = "example-bad"
        cluster = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
        task_definition = {
          family = "example-bad"
          container_definitions = jsonencode([
            {
              name         = "app"
              image        = "example.ecr/app:1.0.0"
              portMappings = [{ name = "http", containerPort = 8080, protocol = "tcp" }]
            }
          ])
          cpu    = 256
          memory = 512
        }
        network_configuration = {
          subnets = ["subnet-0123456789abcdef0"]
        }
        service_connect_configuration = {
          enabled = false
          services = {
            "http" = {
              port_name    = "http"
              client_alias = { port = 8080 }
            }
          }
        }
      }
    }
  }

  expect_failures = [var.services]
}

run "reject_unmatched_connect_port_name" {
  command = plan

  variables {
    services = {
      "bad" = {
        name    = "example-bad"
        cluster = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
        task_definition = {
          family = "example-bad"
          container_definitions = jsonencode([
            {
              name         = "app"
              image        = "example.ecr/app:1.0.0"
              portMappings = [{ name = "http", containerPort = 8080, protocol = "tcp" }]
            }
          ])
          cpu    = 256
          memory = 512
        }
        network_configuration = {
          subnets = ["subnet-0123456789abcdef0"]
        }
        service_connect_configuration = {
          enabled = true
          services = {
            "grpc" = {
              port_name    = "grpc"
              client_alias = { port = 9000 }
            }
          }
        }
      }
    }
  }

  expect_failures = [var.services]
}

run "reject_connect_alias_port_out_of_range" {
  command = plan

  variables {
    services = {
      "bad" = {
        name    = "example-bad"
        cluster = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
        task_definition = {
          family = "example-bad"
          container_definitions = jsonencode([
            {
              name         = "app"
              image        = "example.ecr/app:1.0.0"
              portMappings = [{ name = "http", containerPort = 8080, protocol = "tcp" }]
            }
          ])
          cpu    = 256
          memory = 512
        }
        network_configuration = {
          subnets = ["subnet-0123456789abcdef0"]
        }
        service_connect_configuration = {
          enabled = true
          services = {
            "http" = {
              port_name    = "http"
              client_alias = { port = 0 }
            }
          }
        }
      }
    }
  }

  expect_failures = [var.services]
}

run "reject_blank_connect_secret_option" {
  command = plan

  variables {
    services = {
      "bad" = {
        name    = "example-bad"
        cluster = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
        task_definition = {
          family = "example-bad"
          container_definitions = jsonencode([
            {
              name         = "app"
              image        = "example.ecr/app:1.0.0"
              portMappings = [{ name = "http", containerPort = 8080, protocol = "tcp" }]
            }
          ])
          cpu    = 256
          memory = 512
        }
        network_configuration = {
          subnets = ["subnet-0123456789abcdef0"]
        }
        service_connect_configuration = {
          enabled = true
          log_configuration = {
            log_driver = "awslogs"
            secret_options = {
              "token" = { name = " ", value_from = " " }
            }
          }
        }
      }
    }
  }

  expect_failures = [var.services]
}

run "reject_registry_pair_and_port" {
  command = plan

  variables {
    services = {
      "bad" = {
        name    = "example-bad"
        cluster = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
        task_definition = {
          family                = "example-bad"
          container_definitions = jsonencode([{ name = "app", image = "example.ecr/app:1.0.0" }])
          cpu                   = 256
          memory                = 512
        }
        network_configuration = {
          subnets = ["subnet-0123456789abcdef0"]
        }
        service_registries = {
          registry_arn   = "arn:aws:servicediscovery:eu-west-1:123456789012:service/srv-0123456789abcdef0"
          container_name = "app"
          container_port = 8080
          port           = 8080
        }
      }
    }
  }

  expect_failures = [var.services]
}
run "reject_blank_service_name" {
  command = plan

  variables {
    services = {
      "bad" = {
        name    = " "
        cluster = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
        task_definition = {
          family                = "example-bad"
          container_definitions = jsonencode([{ name = "app", image = "example.ecr/app:1.0.0" }])
          cpu                   = 256
          memory                = 512
        }
        network_configuration = {
          subnets = ["subnet-0123456789abcdef0"]
        }
      }
    }
  }

  expect_failures = [var.services]
}

run "reject_bad_launch_type" {
  command = plan

  variables {
    services = {
      "bad" = {
        name        = "example-bad"
        cluster     = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
        launch_type = "KUBERNETES"
        task_definition = {
          family                = "example-bad"
          container_definitions = jsonencode([{ name = "app", image = "example.ecr/app:1.0.0" }])
          cpu                   = 256
          memory                = 512
        }
        network_configuration = {
          subnets = ["subnet-0123456789abcdef0"]
        }
      }
    }
  }

  expect_failures = [var.services]
}

run "reject_bad_propagate_tags" {
  command = plan

  variables {
    services = {
      "bad" = {
        name           = "example-bad"
        cluster        = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
        propagate_tags = "SERVICE,TASK"
        task_definition = {
          family                = "example-bad"
          container_definitions = jsonencode([{ name = "app", image = "example.ecr/app:1.0.0" }])
          cpu                   = 256
          memory                = 512
        }
        network_configuration = {
          subnets = ["subnet-0123456789abcdef0"]
        }
      }
    }
  }

  expect_failures = [var.services]
}

run "reject_empty_subnets" {
  command = plan

  variables {
    services = {
      "bad" = {
        name    = "example-bad"
        cluster = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
        task_definition = {
          family                = "example-bad"
          container_definitions = jsonencode([{ name = "app", image = "example.ecr/app:1.0.0" }])
          cpu                   = 256
          memory                = 512
        }
        network_configuration = {
          subnets = []
        }
      }
    }
  }

  expect_failures = [var.services]
}

run "reject_fractional_alias_port" {
  command = plan

  variables {
    services = {
      "bad" = {
        name    = "example-bad"
        cluster = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
        task_definition = {
          family = "example-bad"
          container_definitions = jsonencode([
            {
              name         = "app"
              image        = "example.ecr/app:1.0.0"
              portMappings = [{ name = "http", containerPort = 8080, protocol = "tcp" }]
            }
          ])
          cpu    = 256
          memory = 512
        }
        network_configuration = {
          subnets = ["subnet-0123456789abcdef0"]
        }
        service_connect_configuration = {
          enabled = true
          services = {
            "http" = {
              port_name    = "http"
              client_alias = { port = 8080.5 }
            }
          }
        }
      }
    }
  }

  expect_failures = [var.services]
}

run "valid_bridge_registry_pair" {
  command = plan

  variables {
    services = {
      "legacy" = {
        name        = "example-legacy"
        cluster     = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
        launch_type = "EC2"
        task_definition = {
          family                   = "example-legacy"
          container_definitions    = jsonencode([{ name = "app", image = "example.ecr/app:1.0.0", portMappings = [{ containerPort = 8080, protocol = "tcp" }] }])
          network_mode             = "bridge"
          requires_compatibilities = ["EC2"]
        }
        service_registries = {
          registry_arn   = "arn:aws:servicediscovery:eu-west-1:123456789012:service/srv-0123456789abcdef0"
          container_name = "app"
          container_port = 8080
        }
      }
    }
  }

  assert {
    condition     = aws_ecs_service.service["legacy"].launch_type == "EC2"
    error_message = "the bridge service must launch on EC2"
  }

  assert {
    condition     = length(aws_ecs_service.service["legacy"].service_registries) == 1 && aws_ecs_service.service["legacy"].service_registries[0].container_name == "app" && aws_ecs_service.service["legacy"].service_registries[0].container_port == 8080
    error_message = "bridge services must register with the container pair from the task definition"
  }
}

run "reject_bridge_registry_without_pair" {
  command = plan

  variables {
    services = {
      "bad" = {
        name    = "example-bad"
        cluster = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
        task_definition = {
          family                   = "example-bad"
          container_definitions    = jsonencode([{ name = "app", image = "example.ecr/app:1.0.0" }])
          network_mode             = "bridge"
          requires_compatibilities = ["EC2"]
        }
        service_registries = {
          registry_arn = "arn:aws:servicediscovery:eu-west-1:123456789012:service/srv-0123456789abcdef0"
        }
      }
    }
  }

  expect_failures = [var.services]
}

run "reject_bridge_registry_port_only" {
  command = plan

  variables {
    services = {
      "bad" = {
        name    = "example-bad"
        cluster = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
        task_definition = {
          family                   = "example-bad"
          container_definitions    = jsonencode([{ name = "app", image = "example.ecr/app:1.0.0" }])
          network_mode             = "bridge"
          requires_compatibilities = ["EC2"]
        }
        service_registries = {
          registry_arn = "arn:aws:servicediscovery:eu-west-1:123456789012:service/srv-0123456789abcdef0"
          port         = 8080
        }
      }
    }
  }

  expect_failures = [var.services]
}

run "managed_capacity_provider_strategy" {
  command = plan

  variables {
    services = {
      "web" = {
        name    = "example-web"
        cluster = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
        task_definition = {
          family                   = "example-web"
          container_definitions    = jsonencode([{ name = "web", image = "example.ecr/web:1.0.0" }])
          network_mode             = "bridge"
          requires_compatibilities = ["EC2"]
        }
        capacity_provider_strategy = [
          { capacity_provider = "example-ecs", weight = 1, base = 0 }
        ]
      }
    }
  }

  assert {
    condition     = length(aws_ecs_service.service["web"].capacity_provider_strategy) == 1 && one([for c in aws_ecs_service.service["web"].capacity_provider_strategy : c.capacity_provider]) == "example-ecs"
    error_message = "the capacity provider strategy must pass through"
  }
}

run "connect_client_only" {
  command = plan

  variables {
    services = {
      "api" = {
        name    = "example-api"
        cluster = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
        task_definition = {
          family                = "example-api"
          container_definitions = jsonencode([{ name = "api", image = "example.ecr/api:1.0.0" }])
          cpu                   = 256
          memory                = 512
        }
        network_configuration = {
          subnets = ["subnet-0123456789abcdef0"]
        }
        service_connect_configuration = {
          enabled = true
        }
      }
    }
  }

  assert {
    condition     = length(aws_ecs_service.service["api"].service_connect_configuration) == 1 && length(aws_ecs_service.service["api"].service_connect_configuration[0].service) == 0
    error_message = "a client-only Service Connect configuration plans no service entries"
  }
}

run "managed_load_balancer" {
  command = plan

  variables {
    services = {
      "api" = {
        name    = "example-api"
        cluster = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
        task_definition = {
          family = "example-api"
          container_definitions = jsonencode([
            {
              name  = "api"
              image = "example.ecr/api:1.0.0"
              portMappings = [
                { name = "http", containerPort = 8080, protocol = "tcp" }
              ]
            }
          ])
          cpu    = 256
          memory = 512
        }
        network_configuration = {
          subnets = ["subnet-0123456789abcdef0"]
        }
        load_balancers = {
          "http" = {
            target_group_arn = "arn:aws:elasticloadbalancing:eu-west-1:123456789012:targetgroup/example/0123456789abcdef"
            container_name   = "api"
            container_port   = 8080
          }
        }
      }
    }
  }

  assert {
    condition     = length(aws_ecs_service.service["api"].load_balancer) == 1 && one([for lb in aws_ecs_service.service["api"].load_balancer : lb.container_port]) == 8080
    error_message = "the load balancer wiring must pass through"
  }
}

run "reject_ingress_override_out_of_range" {
  command = plan

  variables {
    services = {
      "bad" = {
        name    = "example-bad"
        cluster = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
        task_definition = {
          family = "example-bad"
          container_definitions = jsonencode([
            {
              name         = "app"
              image        = "example.ecr/app:1.0.0"
              portMappings = [{ name = "http", containerPort = 8080, protocol = "tcp" }]
            }
          ])
          cpu    = 256
          memory = 512
        }
        network_configuration = {
          subnets = ["subnet-0123456789abcdef0"]
        }
        service_connect_configuration = {
          enabled = true
          services = {
            "http" = {
              port_name             = "http"
              ingress_port_override = 70000
              client_alias          = { port = 8080 }
            }
          }
        }
      }
    }
  }

  expect_failures = [var.services]
}

run "reject_nested_task_invalid_json" {
  command = plan

  variables {
    services = {
      "bad" = {
        name    = "example-bad"
        cluster = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
        task_definition = {
          family                   = "example-bad"
          container_definitions    = "not-json"
          network_mode             = "bridge"
          requires_compatibilities = ["EC2"]
        }
      }
    }
  }

  expect_failures = [var.services]
}

run "reject_nested_task_fargate_without_cpu" {
  command = plan

  variables {
    services = {
      "bad" = {
        name    = "example-bad"
        cluster = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
        task_definition = {
          family                = "example-bad"
          container_definitions = jsonencode([{ name = "app", image = "example.ecr/app:1.0.0" }])
        }
        network_configuration = {
          subnets = ["subnet-0123456789abcdef0"]
        }
      }
    }
  }

  expect_failures = [var.services]
}

run "reject_nested_task_json_object" {
  command = plan

  variables {
    services = {
      "bad" = {
        name    = "example-bad"
        cluster = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
        task_definition = {
          family                   = "example-bad"
          container_definitions    = jsonencode({ app = { name = "app", image = "example.ecr/app:1.0.0" } })
          network_mode             = "bridge"
          requires_compatibilities = ["EC2"]
        }
      }
    }
  }

  expect_failures = [var.services]
}

run "reject_nested_task_json_scalar" {
  command = plan

  variables {
    services = {
      "bad" = {
        name    = "example-bad"
        cluster = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
        task_definition = {
          family                   = "example-bad"
          container_definitions    = jsonencode("app")
          network_mode             = "bridge"
          requires_compatibilities = ["EC2"]
        }
      }
    }
  }

  expect_failures = [var.services]
}
