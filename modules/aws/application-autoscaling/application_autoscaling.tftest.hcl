mock_provider "aws" {}

run "empty" {
  command = plan

  variables {
    scalable_targets = {}
  }

  assert {
    condition     = length(output.scalable_target_arns) == 0
    error_message = "an empty input must plan no scalable targets"
  }

  assert {
    condition     = length(output.policy_arns) == 0
    error_message = "an empty input must produce empty policy outputs"
  }

  assert {
    condition     = length(output.scheduled_action_arns) == 0
    error_message = "an empty input must produce empty scheduled action outputs"
  }
}

run "valid_ecs_target_tracking" {
  command = plan

  variables {
    scalable_targets = {
      "ecs" = {
        min_capacity       = 1
        max_capacity       = 10
        service_namespace  = "ecs"
        scalable_dimension = "ecs:service:DesiredCount"
        resource_id        = "service/example-cluster/example-api"

        policies = {
          "cpu" = {
            name = "example-cpu"

            target_tracking_scaling_policy_configuration = {
              target_value = 60

              predefined_metric_specification = {
                predefined_metric_type = "ECSServiceAverageCPUUtilization"
              }
            }
          }
        }

        scheduled_actions = {
          "night" = {
            name     = "example-night"
            schedule = "cron(0 22 * * ? *)"
            timezone = "Europe/Madrid"

            scalable_target_action = {
              min_capacity = "1"
              max_capacity = "2"
            }
          }
        }
      }
    }
  }

  assert {
    condition     = length(output.scalable_target_arns) == 1
    error_message = "one input entry must plan one scalable target"
  }

  assert {
    condition     = contains(keys(output.scalable_target_arns), "ecs")
    error_message = "the target output must be keyed by the map key"
  }

  assert {
    condition     = contains(keys(output.policy_arns), "ecs.cpu")
    error_message = "the policy output must use target-key.policy-key"
  }

  assert {
    condition     = contains(keys(output.scheduled_action_arns), "ecs.night")
    error_message = "the scheduled action output must use target-key.action-key"
  }

  assert {
    condition     = aws_appautoscaling_policy.policy["ecs.cpu"].policy_type == "TargetTrackingScaling"
    error_message = "policy_type must be inferred from the target tracking configuration"
  }

  assert {
    condition     = aws_appautoscaling_target.target["ecs"].max_capacity == 10
    error_message = "capacity must pass through to the scalable target"
  }

  assert {
    condition     = aws_appautoscaling_scheduled_action.scheduled_action["ecs.night"].timezone == "Europe/Madrid"
    error_message = "the scheduled action timezone must pass through"
  }
}

run "valid_step_scaling" {
  command = plan

  variables {
    scalable_targets = {
      "ecs" = {
        min_capacity       = 1
        max_capacity       = 10
        service_namespace  = "ecs"
        scalable_dimension = "ecs:service:DesiredCount"
        resource_id        = "service/example-cluster/example-api"

        policies = {
          "reads" = {
            name = "example-reads"

            step_scaling_policy_configuration = {
              adjustment_type         = "ChangeInCapacity"
              cooldown                = 60
              metric_aggregation_type = "Maximum"

              step_adjustments = [
                {
                  metric_interval_upper_bound = "0"
                  scaling_adjustment          = -1
                },
                {
                  metric_interval_lower_bound = "0"
                  scaling_adjustment          = 1
                }
              ]
            }
          }
        }
      }
    }
  }

  assert {
    condition     = aws_appautoscaling_policy.policy["ecs.reads"].policy_type == "StepScaling"
    error_message = "policy_type must be inferred as StepScaling when the step configuration is set"
  }

  assert {
    condition     = length(aws_appautoscaling_policy.policy["ecs.reads"].step_scaling_policy_configuration[0].step_adjustment) == 2
    error_message = "step adjustments must pass through"
  }

  assert {
    condition     = contains(keys(output.policy_arns), "ecs.reads")
    error_message = "the step policy output must use target-key.policy-key"
  }
}

run "valid_customized_metric" {
  command = plan

  variables {
    scalable_targets = {
      "ecs" = {
        min_capacity       = 1
        max_capacity       = 4
        service_namespace  = "ecs"
        scalable_dimension = "ecs:service:DesiredCount"
        resource_id        = "service/example-cluster/example-worker"

        policies = {
          "backlog" = {
            name        = "example-backlog"
            policy_type = "TargetTrackingScaling"

            target_tracking_scaling_policy_configuration = {
              target_value       = 100
              scale_in_cooldown  = 300
              scale_out_cooldown = 60

              customized_metric_specification = {
                metric_name = "RunningTaskCount"
                namespace   = "ECS/ContainerInsights"
                statistic   = "Average"

                dimensions = [
                  { name = "ClusterName", value = "example-cluster" },
                  { name = "ServiceName", value = "example-worker" }
                ]
              }
            }
          }
        }
      }
    }
  }

  assert {
    condition     = aws_appautoscaling_policy.policy["ecs.backlog"].target_tracking_scaling_policy_configuration[0].customized_metric_specification[0].metric_name == "RunningTaskCount"
    error_message = "the customized metric name must pass through"
  }

  assert {
    condition     = length(aws_appautoscaling_policy.policy["ecs.backlog"].target_tracking_scaling_policy_configuration[0].customized_metric_specification[0].dimensions) == 2
    error_message = "customized metric dimensions must pass through"
  }
}

run "valid_suspended_tagged" {
  command = plan

  variables {
    scalable_targets = {
      "rds" = {
        min_capacity       = 1
        max_capacity       = 15
        service_namespace  = "rds"
        scalable_dimension = "rds:cluster:ReadReplicaCount"
        resource_id        = "cluster:example-cluster"
        role_arn           = "arn:aws:iam::123456789012:role/example-application-autoscaling"

        suspended_state = {
          dynamic_scaling_in_suspended  = true
          dynamic_scaling_out_suspended = false
          scheduled_scaling_suspended   = true
        }

        tags = { Environment = "test" }
      }
    }
  }

  assert {
    condition     = aws_appautoscaling_target.target["rds"].suspended_state[0].dynamic_scaling_in_suspended == true
    error_message = "suspended_state must pass through"
  }

  assert {
    condition     = aws_appautoscaling_target.target["rds"].role_arn == "arn:aws:iam::123456789012:role/example-application-autoscaling"
    error_message = "role_arn must pass through"
  }

  assert {
    condition     = aws_appautoscaling_target.target["rds"].tags["Environment"] == "test"
    error_message = "tags must pass through"
  }
}

run "empty_namespace_fail" {
  command = plan

  variables {
    scalable_targets = {
      "bad" = {
        min_capacity       = 1
        max_capacity       = 2
        service_namespace  = " "
        scalable_dimension = "ecs:service:DesiredCount"
        resource_id        = "service/example-cluster/example-api"
      }
    }
  }

  expect_failures = [var.scalable_targets]
}

run "min_above_max_fail" {
  command = plan

  variables {
    scalable_targets = {
      "bad" = {
        min_capacity       = 5
        max_capacity       = 2
        service_namespace  = "ecs"
        scalable_dimension = "ecs:service:DesiredCount"
        resource_id        = "service/example-cluster/example-api"
      }
    }
  }

  expect_failures = [var.scalable_targets]
}

run "negative_min_fail" {
  command = plan

  variables {
    scalable_targets = {
      "bad" = {
        min_capacity       = -1
        max_capacity       = 2
        service_namespace  = "ecs"
        scalable_dimension = "ecs:service:DesiredCount"
        resource_id        = "service/example-cluster/example-api"
      }
    }
  }

  expect_failures = [var.scalable_targets]
}

run "target_key_dot_fail" {
  command = plan

  variables {
    scalable_targets = {
      "bad.key" = {
        min_capacity       = 1
        max_capacity       = 2
        service_namespace  = "ecs"
        scalable_dimension = "ecs:service:DesiredCount"
        resource_id        = "service/example-cluster/example-api"
      }
    }
  }

  expect_failures = [var.scalable_targets]
}

run "policy_key_dot_fail" {
  command = plan

  variables {
    scalable_targets = {
      "ecs" = {
        min_capacity       = 1
        max_capacity       = 2
        service_namespace  = "ecs"
        scalable_dimension = "ecs:service:DesiredCount"
        resource_id        = "service/example-cluster/example-api"

        policies = {
          "bad.key" = {
            name = "example-cpu"

            target_tracking_scaling_policy_configuration = {
              target_value = 60

              predefined_metric_specification = {
                predefined_metric_type = "ECSServiceAverageCPUUtilization"
              }
            }
          }
        }
      }
    }
  }

  expect_failures = [var.scalable_targets]
}

run "duplicate_policy_name_fail" {
  command = plan

  variables {
    scalable_targets = {
      "ecs" = {
        min_capacity       = 1
        max_capacity       = 2
        service_namespace  = "ecs"
        scalable_dimension = "ecs:service:DesiredCount"
        resource_id        = "service/example-cluster/example-api"

        policies = {
          "a" = {
            name = "example-cpu"

            target_tracking_scaling_policy_configuration = {
              target_value = 60

              predefined_metric_specification = {
                predefined_metric_type = "ECSServiceAverageCPUUtilization"
              }
            }
          }

          "b" = {
            name = "Example-CPU"

            target_tracking_scaling_policy_configuration = {
              target_value = 70

              predefined_metric_specification = {
                predefined_metric_type = "ECSServiceAverageCPUUtilization"
              }
            }
          }
        }
      }
    }
  }

  expect_failures = [var.scalable_targets]
}

run "policy_type_mismatch_fail" {
  command = plan

  variables {
    scalable_targets = {
      "ecs" = {
        min_capacity       = 1
        max_capacity       = 2
        service_namespace  = "ecs"
        scalable_dimension = "ecs:service:DesiredCount"
        resource_id        = "service/example-cluster/example-api"

        policies = {
          "cpu" = {
            name        = "example-cpu"
            policy_type = "StepScaling"

            target_tracking_scaling_policy_configuration = {
              target_value = 60

              predefined_metric_specification = {
                predefined_metric_type = "ECSServiceAverageCPUUtilization"
              }
            }
          }
        }
      }
    }
  }

  expect_failures = [var.scalable_targets]
}

run "both_configs_fail" {
  command = plan

  variables {
    scalable_targets = {
      "ecs" = {
        min_capacity       = 1
        max_capacity       = 2
        service_namespace  = "ecs"
        scalable_dimension = "ecs:service:DesiredCount"
        resource_id        = "service/example-cluster/example-api"

        policies = {
          "both" = {
            name = "example-both"

            step_scaling_policy_configuration = {
              adjustment_type = "ChangeInCapacity"
            }

            target_tracking_scaling_policy_configuration = {
              target_value = 60

              predefined_metric_specification = {
                predefined_metric_type = "ECSServiceAverageCPUUtilization"
              }
            }
          }
        }
      }
    }
  }

  expect_failures = [var.scalable_targets]
}

run "no_config_fail" {
  command = plan

  variables {
    scalable_targets = {
      "ecs" = {
        min_capacity       = 1
        max_capacity       = 2
        service_namespace  = "ecs"
        scalable_dimension = "ecs:service:DesiredCount"
        resource_id        = "service/example-cluster/example-api"

        policies = {
          "empty" = {
            name = "example-empty"
          }
        }
      }
    }
  }

  expect_failures = [var.scalable_targets]
}

run "bad_adjustment_type_fail" {
  command = plan

  variables {
    scalable_targets = {
      "ecs" = {
        min_capacity       = 1
        max_capacity       = 2
        service_namespace  = "ecs"
        scalable_dimension = "ecs:service:DesiredCount"
        resource_id        = "service/example-cluster/example-api"

        policies = {
          "step" = {
            name = "example-step"

            step_scaling_policy_configuration = {
              adjustment_type = "Absolute"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.scalable_targets]
}

run "zero_scaling_adjustment_fail" {
  command = plan

  variables {
    scalable_targets = {
      "ecs" = {
        min_capacity       = 1
        max_capacity       = 2
        service_namespace  = "ecs"
        scalable_dimension = "ecs:service:DesiredCount"
        resource_id        = "service/example-cluster/example-api"

        policies = {
          "step" = {
            name = "example-step"

            step_scaling_policy_configuration = {
              adjustment_type = "ChangeInCapacity"

              step_adjustments = [
                { metric_interval_upper_bound = "0", scaling_adjustment = 0 }
              ]
            }
          }
        }
      }
    }
  }

  expect_failures = [var.scalable_targets]
}

run "step_bounds_order_fail" {
  command = plan

  variables {
    scalable_targets = {
      "ecs" = {
        min_capacity       = 1
        max_capacity       = 2
        service_namespace  = "ecs"
        scalable_dimension = "ecs:service:DesiredCount"
        resource_id        = "service/example-cluster/example-api"

        policies = {
          "step" = {
            name = "example-step"

            step_scaling_policy_configuration = {
              adjustment_type = "ChangeInCapacity"

              step_adjustments = [
                { metric_interval_lower_bound = "10", metric_interval_upper_bound = "0", scaling_adjustment = 1 }
              ]
            }
          }
        }
      }
    }
  }

  expect_failures = [var.scalable_targets]
}

run "non_numeric_bound_fail" {
  command = plan

  variables {
    scalable_targets = {
      "ecs" = {
        min_capacity       = 1
        max_capacity       = 2
        service_namespace  = "ecs"
        scalable_dimension = "ecs:service:DesiredCount"
        resource_id        = "service/example-cluster/example-api"

        policies = {
          "step" = {
            name = "example-step"

            step_scaling_policy_configuration = {
              adjustment_type = "ChangeInCapacity"

              step_adjustments = [
                { metric_interval_upper_bound = "zero", scaling_adjustment = 1 }
              ]
            }
          }
        }
      }
    }
  }

  expect_failures = [var.scalable_targets]
}

run "target_value_zero_fail" {
  command = plan

  variables {
    scalable_targets = {
      "ecs" = {
        min_capacity       = 1
        max_capacity       = 2
        service_namespace  = "ecs"
        scalable_dimension = "ecs:service:DesiredCount"
        resource_id        = "service/example-cluster/example-api"

        policies = {
          "cpu" = {
            name = "example-cpu"

            target_tracking_scaling_policy_configuration = {
              target_value = 0

              predefined_metric_specification = {
                predefined_metric_type = "ECSServiceAverageCPUUtilization"
              }
            }
          }
        }
      }
    }
  }

  expect_failures = [var.scalable_targets]
}

run "both_metric_specs_fail" {
  command = plan

  variables {
    scalable_targets = {
      "ecs" = {
        min_capacity       = 1
        max_capacity       = 2
        service_namespace  = "ecs"
        scalable_dimension = "ecs:service:DesiredCount"
        resource_id        = "service/example-cluster/example-api"

        policies = {
          "cpu" = {
            name = "example-cpu"

            target_tracking_scaling_policy_configuration = {
              target_value = 60

              predefined_metric_specification = {
                predefined_metric_type = "ECSServiceAverageCPUUtilization"
              }

              customized_metric_specification = {
                metric_name = "RunningTaskCount"
                namespace   = "ECS/ContainerInsights"
                statistic   = "Average"
              }
            }
          }
        }
      }
    }
  }

  expect_failures = [var.scalable_targets]
}

run "no_metric_spec_fail" {
  command = plan

  variables {
    scalable_targets = {
      "ecs" = {
        min_capacity       = 1
        max_capacity       = 2
        service_namespace  = "ecs"
        scalable_dimension = "ecs:service:DesiredCount"
        resource_id        = "service/example-cluster/example-api"

        policies = {
          "cpu" = {
            name = "example-cpu"

            target_tracking_scaling_policy_configuration = {
              target_value = 60
            }
          }
        }
      }
    }
  }

  expect_failures = [var.scalable_targets]
}

run "alb_without_label_fail" {
  command = plan

  variables {
    scalable_targets = {
      "ecs" = {
        min_capacity       = 1
        max_capacity       = 2
        service_namespace  = "ecs"
        scalable_dimension = "ecs:service:DesiredCount"
        resource_id        = "service/example-cluster/example-api"

        policies = {
          "requests" = {
            name = "example-requests"

            target_tracking_scaling_policy_configuration = {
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

  expect_failures = [var.scalable_targets]
}

run "bad_statistic_fail" {
  command = plan

  variables {
    scalable_targets = {
      "ecs" = {
        min_capacity       = 1
        max_capacity       = 2
        service_namespace  = "ecs"
        scalable_dimension = "ecs:service:DesiredCount"
        resource_id        = "service/example-cluster/example-api"

        policies = {
          "cpu" = {
            name = "example-cpu"

            target_tracking_scaling_policy_configuration = {
              target_value = 60

              customized_metric_specification = {
                metric_name = "RunningTaskCount"
                namespace   = "ECS/ContainerInsights"
                statistic   = "P95"
              }
            }
          }
        }
      }
    }
  }

  expect_failures = [var.scalable_targets]
}

run "scheduled_no_capacity_fail" {
  command = plan

  variables {
    scalable_targets = {
      "ecs" = {
        min_capacity       = 1
        max_capacity       = 2
        service_namespace  = "ecs"
        scalable_dimension = "ecs:service:DesiredCount"
        resource_id        = "service/example-cluster/example-api"

        scheduled_actions = {
          "empty" = {
            name                   = "example-empty"
            schedule               = "cron(0 22 * * ? *)"
            scalable_target_action = {}
          }
        }
      }
    }
  }

  expect_failures = [var.scalable_targets]
}

run "scheduled_capacity_order_fail" {
  command = plan

  variables {
    scalable_targets = {
      "ecs" = {
        min_capacity       = 1
        max_capacity       = 2
        service_namespace  = "ecs"
        scalable_dimension = "ecs:service:DesiredCount"
        resource_id        = "service/example-cluster/example-api"

        scheduled_actions = {
          "night" = {
            name     = "example-night"
            schedule = "cron(0 22 * * ? *)"

            scalable_target_action = {
              min_capacity = "10"
              max_capacity = "2"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.scalable_targets]
}

run "scheduled_empty_schedule_fail" {
  command = plan

  variables {
    scalable_targets = {
      "ecs" = {
        min_capacity       = 1
        max_capacity       = 2
        service_namespace  = "ecs"
        scalable_dimension = "ecs:service:DesiredCount"
        resource_id        = "service/example-cluster/example-api"

        scheduled_actions = {
          "night" = {
            name     = "example-night"
            schedule = " "

            scalable_target_action = {
              min_capacity = "1"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.scalable_targets]
}

run "scheduled_key_dot_fail" {
  command = plan

  variables {
    scalable_targets = {
      "ecs" = {
        min_capacity       = 1
        max_capacity       = 2
        service_namespace  = "ecs"
        scalable_dimension = "ecs:service:DesiredCount"
        resource_id        = "service/example-cluster/example-api"

        scheduled_actions = {
          "bad.key" = {
            name     = "example-night"
            schedule = "cron(0 22 * * ? *)"

            scalable_target_action = {
              min_capacity = "1"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.scalable_targets]
}

run "blank_custom_metric_name_fail" {
  command = plan

  variables {
    scalable_targets = {
      "ecs" = {
        min_capacity       = 1
        max_capacity       = 2
        service_namespace  = "ecs"
        scalable_dimension = "ecs:service:DesiredCount"
        resource_id        = "service/example-cluster/example-api"

        policies = {
          "cpu" = {
            name = "example-cpu"

            target_tracking_scaling_policy_configuration = {
              target_value = 60

              customized_metric_specification = {
                metric_name = " "
                namespace   = "ECS/ContainerInsights"
                statistic   = "Average"
              }
            }
          }
        }
      }
    }
  }

  expect_failures = [var.scalable_targets]
}

run "fractional_scaling_adjustment_fail" {
  command = plan

  variables {
    scalable_targets = {
      "ecs" = {
        min_capacity       = 1
        max_capacity       = 2
        service_namespace  = "ecs"
        scalable_dimension = "ecs:service:DesiredCount"
        resource_id        = "service/example-cluster/example-api"

        policies = {
          "step" = {
            name = "example-step"

            step_scaling_policy_configuration = {
              adjustment_type = "ChangeInCapacity"

              step_adjustments = [
                { metric_interval_upper_bound = "0", scaling_adjustment = 1.5 }
              ]
            }
          }
        }
      }
    }
  }

  expect_failures = [var.scalable_targets]
}

run "fractional_scheduled_capacity_fail" {
  command = plan

  variables {
    scalable_targets = {
      "ecs" = {
        min_capacity       = 1
        max_capacity       = 2
        service_namespace  = "ecs"
        scalable_dimension = "ecs:service:DesiredCount"
        resource_id        = "service/example-cluster/example-api"

        scheduled_actions = {
          "night" = {
            name     = "example-night"
            schedule = "cron(0 22 * * ? *)"

            scalable_target_action = {
              min_capacity = "1.5"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.scalable_targets]
}

run "blank_alb_label_fail" {
  command = plan

  variables {
    scalable_targets = {
      "ecs" = {
        min_capacity       = 1
        max_capacity       = 2
        service_namespace  = "ecs"
        scalable_dimension = "ecs:service:DesiredCount"
        resource_id        = "service/example-cluster/example-api"

        policies = {
          "requests" = {
            name = "example-requests"

            target_tracking_scaling_policy_configuration = {
              target_value = 1000

              predefined_metric_specification = {
                predefined_metric_type = "ALBRequestCountPerTarget"
                resource_label         = " "
              }
            }
          }
        }
      }
    }
  }

  expect_failures = [var.scalable_targets]
}
