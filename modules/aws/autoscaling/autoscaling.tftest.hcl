mock_provider "aws" {}

run "empty" {
  command = plan

  variables {
    autoscaling_groups = {}
  }

  assert {
    condition     = length(output.autoscaling_group_arns) == 0
    error_message = "an empty input must plan no Auto Scaling groups"
  }

  assert {
    condition     = length(output.autoscaling_policy_arns) == 0 && length(output.autoscaling_schedule_arns) == 0 && length(output.autoscaling_lifecycle_hook_names) == 0
    error_message = "an empty input must produce empty nested resource outputs"
  }
}

run "valid_group" {
  command = plan

  variables {
    autoscaling_groups = {
      "web" = {
        name             = "example-web"
        min_size         = 1
        max_size         = 3
        desired_capacity = 2

        vpc_zone_identifier = ["subnet-0123456789abcdef0"]
        launch_template = {
          id      = "lt-0123456789abcdef0"
          version = "$Default"
        }

        health_check_type = "ELB"
        target_group_arns = ["arn:aws:elasticloadbalancing:eu-west-1:123456789012:targetgroup/example/0123456789abcdef"]

        tags = { Environment = "test" }

        policies = {
          "cpu" = {
            name        = "example-cpu"
            policy_type = "TargetTrackingScaling"
            target_tracking_configuration = {
              target_value = 60
              predefined_metric_specification = {
                predefined_metric_type = "ASGAverageCPUUtilization"
              }
            }
          }
        }

        schedules = {
          "night" = {
            scheduled_action_name = "example-night"
            min_size              = 1
            max_size              = 2
            desired_capacity      = 1
            recurrence            = "0 22 * * *"
            time_zone             = "Europe/Madrid"
          }
        }

        lifecycle_hooks = {
          "launch" = {
            name                 = "example-launch"
            lifecycle_transition = "autoscaling:EC2_INSTANCE_LAUNCHING"
            heartbeat_timeout    = 300
            default_result       = "CONTINUE"
          }
        }
      }
    }
  }

  assert {
    condition     = length(output.autoscaling_group_arns) == 1
    error_message = "one group entry must plan one Auto Scaling group"
  }

  assert {
    condition     = length(output.autoscaling_policy_arns) == 1 && length(output.autoscaling_schedule_arns) == 1 && length(output.autoscaling_lifecycle_hook_names) == 1
    error_message = "nested policies, schedules and hooks must be keyed by group and entry"
  }

  assert {
    condition     = aws_autoscaling_group.group["web"].min_size == 1 && aws_autoscaling_group.group["web"].max_size == 3
    error_message = "capacity bounds must pass through to the group"
  }

  assert {
    condition     = length(aws_autoscaling_group.group["web"].tag) == 2
    error_message = "tags must include the caller tags plus the Name tag"
  }

  assert {
    condition     = aws_autoscaling_policy.policy["web.cpu"].policy_type == "TargetTrackingScaling"
    error_message = "policy type must pass through to the scaling policy"
  }

  assert {
    condition     = aws_autoscaling_schedule.schedule["web.night"].recurrence == "0 22 * * *"
    error_message = "schedule recurrence must pass through"
  }

  assert {
    condition     = aws_autoscaling_lifecycle_hook.lifecycle_hook["web.launch"].heartbeat_timeout == 300
    error_message = "lifecycle hook heartbeat must pass through"
  }
}

run "valid_mixed_instances" {
  command = plan

  variables {
    autoscaling_groups = {
      "mixed" = {
        name     = "example-mixed"
        min_size = 1
        max_size = 5

        vpc_zone_identifier = ["subnet-0123456789abcdef0"]

        mixed_instances_policy = {
          launch_template = {
            launch_template_specification = {
              launch_template_id = "lt-0123456789abcdef0"
              version            = "$Latest"
            }
            override = [
              { instance_type = "m6i.large", weighted_capacity = "2" },
              { instance_type = "m6a.large" },
            ]
          }
          instances_distribution = {
            on_demand_base_capacity                  = 1
            on_demand_percentage_above_base_capacity = 50
            spot_allocation_strategy                 = "capacity-optimized"
          }
        }
      }
    }
  }

  assert {
    condition     = length(output.autoscaling_group_arns) == 1
    error_message = "a mixed instances group must plan"
  }

  assert {
    condition     = aws_autoscaling_group.group["mixed"].mixed_instances_policy[0].launch_template[0].override[0].instance_type == "m6i.large"
    error_message = "mixed instance overrides must pass through"
  }
}

run "valid_full_group" {
  command = plan

  variables {
    autoscaling_groups = {
      "full" = {
        name             = "example-full"
        min_size         = 1
        max_size         = 4
        desired_capacity = 2

        vpc_zone_identifier = ["subnet-0123456789abcdef0"]
        launch_template = {
          id      = "lt-0123456789abcdef0"
          version = "$Default"
        }

        availability_zone_distribution = {
          capacity_distribution_strategy = "balanced-best-effort"
        }

        capacity_reservation_specification = {
          capacity_reservation_preference = "capacity-reservations-first"
          capacity_reservation_target = {
            capacity_reservation_ids = ["cr-0123456789abcdef0"]
          }
        }

        instance_maintenance_policy = {
          min_healthy_percentage = 90
          max_healthy_percentage = 110
        }

        instance_lifecycle_policy = {
          retention_triggers = {
            terminate_hook_abandon = "retain"
          }
        }

        instance_refresh = {
          strategy = "Rolling"
          triggers = ["tag"]
          preferences = {
            checkpoint_delay       = 300
            checkpoint_percentages = [20, 50, 100]
            instance_warmup        = 120
            min_healthy_percentage = 90
            max_healthy_percentage = 110
            alarm_specification = {
              alarms = ["arn:aws:cloudwatch:eu-west-1:123456789012:alarm:example"]
            }
          }
        }

        warm_pool = {
          pool_state                  = "Stopped"
          min_size                    = 1
          max_group_prepared_capacity = 2
          instance_reuse_policy = {
            reuse_on_scale_in = true
          }
        }

        tags = { Environment = "test" }
      }
    }
  }

  assert {
    condition     = aws_autoscaling_group.group["full"].capacity_reservation_specification[0].capacity_reservation_preference == "capacity-reservations-first"
    error_message = "capacity reservation specification must pass through"
  }

  assert {
    condition     = aws_autoscaling_group.group["full"].instance_refresh[0].preferences[0].checkpoint_percentages[2] == 100
    error_message = "instance refresh preferences must pass through"
  }

  assert {
    condition     = aws_autoscaling_group.group["full"].warm_pool[0].instance_reuse_policy[0].reuse_on_scale_in == true
    error_message = "warm pool reuse policy must pass through"
  }
}

run "valid_maintenance_policy_sentinels" {
  command = plan

  variables {
    autoscaling_groups = {
      "sentinel" = {
        name     = "example-sentinel"
        min_size = 0
        max_size = 1

        vpc_zone_identifier = ["subnet-0123456789abcdef0"]
        launch_template     = { id = "lt-0123456789abcdef0" }

        instance_maintenance_policy = {
          min_healthy_percentage = -1
          max_healthy_percentage = -1
        }
      }
    }
  }

  assert {
    condition     = length(output.autoscaling_group_arns) == 1
    error_message = "both -1 maintenance policy sentinels must be accepted"
  }
}

run "key_with_dot_fail" {
  command = plan

  variables {
    autoscaling_groups = {
      "web.eu" = {
        name     = "example-web"
        min_size = 0
        max_size = 1

        vpc_zone_identifier = ["subnet-0123456789abcdef0"]
        launch_template     = { id = "lt-0123456789abcdef0" }
      }
    }
  }

  expect_failures = [var.autoscaling_groups]
}

run "maintenance_policy_mixed_sentinel_fail" {
  command = plan

  variables {
    autoscaling_groups = {
      "bad" = {
        name     = "example-web"
        min_size = 0
        max_size = 1

        vpc_zone_identifier = ["subnet-0123456789abcdef0"]
        launch_template     = { id = "lt-0123456789abcdef0" }

        instance_maintenance_policy = {
          min_healthy_percentage = -1
          max_healthy_percentage = 110
        }
      }
    }
  }

  expect_failures = [var.autoscaling_groups]
}

run "name_and_prefix_both_fail" {
  command = plan

  variables {
    autoscaling_groups = {
      "bad" = {
        name                = "example-web"
        name_prefix         = "example-"
        min_size            = 0
        max_size            = 1
        vpc_zone_identifier = ["subnet-0123456789abcdef0"]
        launch_template     = { id = "lt-0123456789abcdef0" }
      }
    }
  }

  expect_failures = [var.autoscaling_groups]
}

run "name_and_prefix_neither_fail" {
  command = plan

  variables {
    autoscaling_groups = {
      "bad" = {
        min_size            = 0
        max_size            = 1
        vpc_zone_identifier = ["subnet-0123456789abcdef0"]
        launch_template     = { id = "lt-0123456789abcdef0" }
      }
    }
  }

  expect_failures = [var.autoscaling_groups]
}

run "min_above_max_fail" {
  command = plan

  variables {
    autoscaling_groups = {
      "bad" = {
        name                = "example-web"
        min_size            = 3
        max_size            = 1
        vpc_zone_identifier = ["subnet-0123456789abcdef0"]
        launch_template     = { id = "lt-0123456789abcdef0" }
      }
    }
  }

  expect_failures = [var.autoscaling_groups]
}

run "desired_outside_bounds_fail" {
  command = plan

  variables {
    autoscaling_groups = {
      "bad" = {
        name                = "example-web"
        min_size            = 1
        max_size            = 2
        desired_capacity    = 5
        vpc_zone_identifier = ["subnet-0123456789abcdef0"]
        launch_template     = { id = "lt-0123456789abcdef0" }
      }
    }
  }

  expect_failures = [var.autoscaling_groups]
}

run "vpc_and_availability_zones_fail" {
  command = plan

  variables {
    autoscaling_groups = {
      "bad" = {
        name                = "example-web"
        min_size            = 0
        max_size            = 1
        vpc_zone_identifier = ["subnet-0123456789abcdef0"]
        availability_zones  = ["eu-west-1a"]
        launch_template     = { id = "lt-0123456789abcdef0" }
      }
    }
  }

  expect_failures = [var.autoscaling_groups]
}

run "no_placement_fail" {
  command = plan

  variables {
    autoscaling_groups = {
      "bad" = {
        name            = "example-web"
        min_size        = 0
        max_size        = 1
        launch_template = { id = "lt-0123456789abcdef0" }
      }
    }
  }

  expect_failures = [var.autoscaling_groups]
}

run "launch_template_and_mixed_fail" {
  command = plan

  variables {
    autoscaling_groups = {
      "bad" = {
        name                = "example-web"
        min_size            = 0
        max_size            = 1
        vpc_zone_identifier = ["subnet-0123456789abcdef0"]
        launch_template     = { id = "lt-0123456789abcdef0" }
        mixed_instances_policy = {
          launch_template = {
            launch_template_specification = { launch_template_id = "lt-0123456789abcdef0" }
          }
        }
      }
    }
  }

  expect_failures = [var.autoscaling_groups]
}

run "no_launch_source_fail" {
  command = plan

  variables {
    autoscaling_groups = {
      "bad" = {
        name                = "example-web"
        min_size            = 0
        max_size            = 1
        vpc_zone_identifier = ["subnet-0123456789abcdef0"]
      }
    }
  }

  expect_failures = [var.autoscaling_groups]
}

run "launch_template_id_and_name_fail" {
  command = plan

  variables {
    autoscaling_groups = {
      "bad" = {
        name                = "example-web"
        min_size            = 0
        max_size            = 1
        vpc_zone_identifier = ["subnet-0123456789abcdef0"]
        launch_template = {
          id   = "lt-0123456789abcdef0"
          name = "example-template"
        }
      }
    }
  }

  expect_failures = [var.autoscaling_groups]
}

run "simple_policy_missing_adjustment_fail" {
  command = plan

  variables {
    autoscaling_groups = {
      "bad" = {
        name                = "example-web"
        min_size            = 0
        max_size            = 1
        vpc_zone_identifier = ["subnet-0123456789abcdef0"]
        launch_template     = { id = "lt-0123456789abcdef0" }
        policies = {
          "simple" = {
            name        = "example-simple"
            policy_type = "SimpleScaling"
          }
        }
      }
    }
  }

  expect_failures = [var.autoscaling_groups]
}

run "step_policy_missing_adjustment_type_fail" {
  command = plan

  variables {
    autoscaling_groups = {
      "bad" = {
        name                = "example-web"
        min_size            = 0
        max_size            = 1
        vpc_zone_identifier = ["subnet-0123456789abcdef0"]
        launch_template     = { id = "lt-0123456789abcdef0" }
        policies = {
          "step" = {
            name        = "example-step"
            policy_type = "StepScaling"
            step_adjustments = [
              { scaling_adjustment = 1, metric_interval_lower_bound = "0" }
            ]
          }
        }
      }
    }
  }

  expect_failures = [var.autoscaling_groups]
}

run "target_tracking_missing_config_fail" {
  command = plan

  variables {
    autoscaling_groups = {
      "bad" = {
        name                = "example-web"
        min_size            = 0
        max_size            = 1
        vpc_zone_identifier = ["subnet-0123456789abcdef0"]
        launch_template     = { id = "lt-0123456789abcdef0" }
        policies = {
          "cpu" = {
            name        = "example-cpu"
            policy_type = "TargetTrackingScaling"
          }
        }
      }
    }
  }

  expect_failures = [var.autoscaling_groups]
}

run "target_tracking_two_metric_specs_fail" {
  command = plan

  variables {
    autoscaling_groups = {
      "bad" = {
        name                = "example-web"
        min_size            = 0
        max_size            = 1
        vpc_zone_identifier = ["subnet-0123456789abcdef0"]
        launch_template     = { id = "lt-0123456789abcdef0" }
        policies = {
          "cpu" = {
            name        = "example-cpu"
            policy_type = "TargetTrackingScaling"
            target_tracking_configuration = {
              target_value = 60
              predefined_metric_specification = {
                predefined_metric_type = "ASGAverageCPUUtilization"
              }
              customized_metric_specification = {
                metric_name = "CPUUtilization"
                namespace   = "AWS/EC2"
                statistic   = "Average"
              }
            }
          }
        }
      }
    }
  }

  expect_failures = [var.autoscaling_groups]
}

run "alb_metric_missing_label_fail" {
  command = plan

  variables {
    autoscaling_groups = {
      "bad" = {
        name                = "example-web"
        min_size            = 0
        max_size            = 1
        vpc_zone_identifier = ["subnet-0123456789abcdef0"]
        launch_template     = { id = "lt-0123456789abcdef0" }
        policies = {
          "requests" = {
            name        = "example-requests"
            policy_type = "TargetTrackingScaling"
            target_tracking_configuration = {
              target_value = 1000
              predefined_metric_specification = {
                predefined_metric_type = "ALBRequestCountPerTarget"
              }
            }
          }
        }
      }
    }
  }

  expect_failures = [var.autoscaling_groups]
}

run "duplicate_policy_names_fail" {
  command = plan

  variables {
    autoscaling_groups = {
      "bad" = {
        name                = "example-web"
        min_size            = 0
        max_size            = 1
        vpc_zone_identifier = ["subnet-0123456789abcdef0"]
        launch_template     = { id = "lt-0123456789abcdef0" }
        policies = {
          "one" = {
            name               = "example-policy"
            policy_type        = "SimpleScaling"
            adjustment_type    = "ChangeInCapacity"
            scaling_adjustment = 1
          }
          "two" = {
            name               = "Example-Policy"
            policy_type        = "SimpleScaling"
            adjustment_type    = "ChangeInCapacity"
            scaling_adjustment = 1
          }
        }
      }
    }
  }

  expect_failures = [var.autoscaling_groups]
}

run "schedule_without_sizes_fail" {
  command = plan

  variables {
    autoscaling_groups = {
      "bad" = {
        name                = "example-web"
        min_size            = 0
        max_size            = 1
        vpc_zone_identifier = ["subnet-0123456789abcdef0"]
        launch_template     = { id = "lt-0123456789abcdef0" }
        schedules = {
          "night" = { scheduled_action_name = "example-night" }
        }
      }
    }
  }

  expect_failures = [var.autoscaling_groups]
}

run "schedule_bounds_fail" {
  command = plan

  variables {
    autoscaling_groups = {
      "bad" = {
        name                = "example-web"
        min_size            = 0
        max_size            = 1
        vpc_zone_identifier = ["subnet-0123456789abcdef0"]
        launch_template     = { id = "lt-0123456789abcdef0" }
        schedules = {
          "night" = {
            scheduled_action_name = "example-night"
            min_size              = 3
            max_size              = 1
          }
        }
      }
    }
  }

  expect_failures = [var.autoscaling_groups]
}

run "lifecycle_transition_fail" {
  command = plan

  variables {
    autoscaling_groups = {
      "bad" = {
        name                = "example-web"
        min_size            = 0
        max_size            = 1
        vpc_zone_identifier = ["subnet-0123456789abcdef0"]
        launch_template     = { id = "lt-0123456789abcdef0" }
        lifecycle_hooks = {
          "bad" = {
            name                 = "example-hook"
            lifecycle_transition = "autoscaling:EC2_INSTANCE_STARTING"
          }
        }
      }
    }
  }

  expect_failures = [var.autoscaling_groups]
}

run "notification_target_without_role_fail" {
  command = plan

  variables {
    autoscaling_groups = {
      "bad" = {
        name                = "example-web"
        min_size            = 0
        max_size            = 1
        vpc_zone_identifier = ["subnet-0123456789abcdef0"]
        launch_template     = { id = "lt-0123456789abcdef0" }
        lifecycle_hooks = {
          "bad" = {
            name                    = "example-hook"
            lifecycle_transition    = "autoscaling:EC2_INSTANCE_LAUNCHING"
            notification_target_arn = "arn:aws:sns:eu-west-1:123456789012:example"
          }
        }
      }
    }
  }

  expect_failures = [var.autoscaling_groups]
}
