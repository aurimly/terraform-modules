mock_provider "aws" {}

run "empty" {
  command = plan

  variables {
    capacity_providers = {}
  }

  assert {
    condition     = length(output.capacity_provider_arns) == 0
    error_message = "an empty input must plan no capacity providers"
  }

  assert {
    condition     = length(output.capacity_provider_names) == 0
    error_message = "an empty input must produce empty name outputs"
  }
}

run "valid_minimal" {
  command = plan

  variables {
    capacity_providers = {
      "ecs" = {
        name = "example-ecs"
        auto_scaling_group_provider = {
          auto_scaling_group_arn = "arn:aws:autoscaling:eu-west-1:123456789012:autoScalingGroup:01234567-89ab-cdef-0123-456789abcdef:autoScalingGroupName/example-ecs"
        }
      }
    }
  }

  assert {
    condition     = length(output.capacity_provider_arns) == 1
    error_message = "one input entry must plan one capacity provider"
  }

  assert {
    condition     = aws_ecs_capacity_provider.capacity_provider["ecs"].name == "example-ecs"
    error_message = "the name must pass through to the capacity provider"
  }

  assert {
    condition     = length(aws_ecs_capacity_provider.capacity_provider["ecs"].auto_scaling_group_provider[0].managed_scaling) == 0
    error_message = "managed_scaling must stay unset when not configured"
  }
}

run "valid_full" {
  command = plan

  variables {
    capacity_providers = {
      "ecs" = {
        name = "example-ecs-full"
        auto_scaling_group_provider = {
          auto_scaling_group_arn         = "arn:aws:autoscaling:eu-west-1:123456789012:autoScalingGroup:01234567-89ab-cdef-0123-456789abcdef:autoScalingGroupName/example-ecs"
          managed_draining               = "ENABLED"
          managed_termination_protection = "ENABLED"

          managed_scaling = {
            instance_warmup_period    = 120
            maximum_scaling_step_size = 10
            minimum_scaling_step_size = 1
            status                    = "ENABLED"
            target_capacity           = 80
          }
        }

        tags = { Environment = "test" }
      }
    }
  }

  assert {
    condition     = aws_ecs_capacity_provider.capacity_provider["ecs"].auto_scaling_group_provider[0].managed_scaling[0].target_capacity == 80
    error_message = "managed_scaling target_capacity must pass through"
  }

  assert {
    condition     = aws_ecs_capacity_provider.capacity_provider["ecs"].auto_scaling_group_provider[0].managed_termination_protection == "ENABLED"
    error_message = "managed termination protection must pass through"
  }

  assert {
    condition     = aws_ecs_capacity_provider.capacity_provider["ecs"].tags["Environment"] == "test"
    error_message = "tags must pass through"
  }
}

run "empty_name_fail" {
  command = plan

  variables {
    capacity_providers = {
      "bad" = {
        name = " "
        auto_scaling_group_provider = {
          auto_scaling_group_arn = "arn:aws:autoscaling:eu-west-1:123456789012:autoScalingGroup:01234567-89ab-cdef-0123-456789abcdef:autoScalingGroupName/example-ecs"
        }
      }
    }
  }

  expect_failures = [var.capacity_providers]
}

run "name_charset_fail" {
  command = plan

  variables {
    capacity_providers = {
      "bad" = {
        name = "example ecs"
        auto_scaling_group_provider = {
          auto_scaling_group_arn = "arn:aws:autoscaling:eu-west-1:123456789012:autoScalingGroup:01234567-89ab-cdef-0123-456789abcdef:autoScalingGroupName/example-ecs"
        }
      }
    }
  }

  expect_failures = [var.capacity_providers]
}

run "managed_draining_enum_fail" {
  command = plan

  variables {
    capacity_providers = {
      "bad" = {
        name = "example-ecs"
        auto_scaling_group_provider = {
          auto_scaling_group_arn = "arn:aws:autoscaling:eu-west-1:123456789012:autoScalingGroup:01234567-89ab-cdef-0123-456789abcdef:autoScalingGroupName/example-ecs"
          managed_draining       = "ON"
        }
      }
    }
  }

  expect_failures = [var.capacity_providers]
}

run "termination_protection_enum_fail" {
  command = plan

  variables {
    capacity_providers = {
      "bad" = {
        name = "example-ecs"
        auto_scaling_group_provider = {
          auto_scaling_group_arn         = "arn:aws:autoscaling:eu-west-1:123456789012:autoScalingGroup:01234567-89ab-cdef-0123-456789abcdef:autoScalingGroupName/example-ecs"
          managed_termination_protection = "on"
        }
      }
    }
  }

  expect_failures = [var.capacity_providers]
}

run "managed_scaling_status_fail" {
  command = plan

  variables {
    capacity_providers = {
      "bad" = {
        name = "example-ecs"
        auto_scaling_group_provider = {
          auto_scaling_group_arn = "arn:aws:autoscaling:eu-west-1:123456789012:autoScalingGroup:01234567-89ab-cdef-0123-456789abcdef:autoScalingGroupName/example-ecs"
          managed_scaling = {
            status = "on"
          }
        }
      }
    }
  }

  expect_failures = [var.capacity_providers]
}

run "managed_scaling_min_step_fail" {
  command = plan

  variables {
    capacity_providers = {
      "bad" = {
        name = "example-ecs"
        auto_scaling_group_provider = {
          auto_scaling_group_arn = "arn:aws:autoscaling:eu-west-1:123456789012:autoScalingGroup:01234567-89ab-cdef-0123-456789abcdef:autoScalingGroupName/example-ecs"
          managed_scaling = {
            minimum_scaling_step_size = 0
          }
        }
      }
    }
  }

  expect_failures = [var.capacity_providers]
}

run "managed_scaling_max_step_fail" {
  command = plan

  variables {
    capacity_providers = {
      "bad" = {
        name = "example-ecs"
        auto_scaling_group_provider = {
          auto_scaling_group_arn = "arn:aws:autoscaling:eu-west-1:123456789012:autoScalingGroup:01234567-89ab-cdef-0123-456789abcdef:autoScalingGroupName/example-ecs"
          managed_scaling = {
            maximum_scaling_step_size = 10001
          }
        }
      }
    }
  }

  expect_failures = [var.capacity_providers]
}

run "managed_scaling_step_order_fail" {
  command = plan

  variables {
    capacity_providers = {
      "bad" = {
        name = "example-ecs"
        auto_scaling_group_provider = {
          auto_scaling_group_arn = "arn:aws:autoscaling:eu-west-1:123456789012:autoScalingGroup:01234567-89ab-cdef-0123-456789abcdef:autoScalingGroupName/example-ecs"
          managed_scaling = {
            minimum_scaling_step_size = 10
            maximum_scaling_step_size = 1
          }
        }
      }
    }
  }

  expect_failures = [var.capacity_providers]
}

run "managed_scaling_target_capacity_fail" {
  command = plan

  variables {
    capacity_providers = {
      "bad" = {
        name = "example-ecs"
        auto_scaling_group_provider = {
          auto_scaling_group_arn = "arn:aws:autoscaling:eu-west-1:123456789012:autoScalingGroup:01234567-89ab-cdef-0123-456789abcdef:autoScalingGroupName/example-ecs"
          managed_scaling = {
            target_capacity = 101
          }
        }
      }
    }
  }

  expect_failures = [var.capacity_providers]
}

run "negative_warmup_fail" {
  command = plan

  variables {
    capacity_providers = {
      "bad" = {
        name = "example-ecs"
        auto_scaling_group_provider = {
          auto_scaling_group_arn = "arn:aws:autoscaling:eu-west-1:123456789012:autoScalingGroup:01234567-89ab-cdef-0123-456789abcdef:autoScalingGroupName/example-ecs"
          managed_scaling = {
            instance_warmup_period = -1
          }
        }
      }
    }
  }

  expect_failures = [var.capacity_providers]
}

run "warmup_too_large_fail" {
  command = plan

  variables {
    capacity_providers = {
      "bad" = {
        name = "example-ecs"
        auto_scaling_group_provider = {
          auto_scaling_group_arn = "arn:aws:autoscaling:eu-west-1:123456789012:autoScalingGroup:01234567-89ab-cdef-0123-456789abcdef:autoScalingGroupName/example-ecs"
          managed_scaling = {
            instance_warmup_period = 10001
          }
        }
      }
    }
  }

  expect_failures = [var.capacity_providers]
}
