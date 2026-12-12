resource "aws_autoscaling_group" "group" {
  for_each = var.autoscaling_groups

  name             = each.value.name
  name_prefix      = each.value.name_prefix
  min_size         = each.value.min_size
  max_size         = each.value.max_size
  desired_capacity = each.value.desired_capacity

  vpc_zone_identifier = length(each.value.vpc_zone_identifier) > 0 ? each.value.vpc_zone_identifier : null
  availability_zones  = length(each.value.availability_zones) > 0 ? each.value.availability_zones : null

  health_check_type         = each.value.health_check_type
  health_check_grace_period = each.value.health_check_grace_period
  default_cooldown          = each.value.default_cooldown
  default_instance_warmup   = each.value.default_instance_warmup

  termination_policies = length(each.value.termination_policies) > 0 ? each.value.termination_policies : null
  suspended_processes  = length(each.value.suspended_processes) > 0 ? each.value.suspended_processes : null
  enabled_metrics      = length(each.value.enabled_metrics) > 0 ? each.value.enabled_metrics : null
  metrics_granularity  = each.value.metrics_granularity

  force_delete                     = each.value.force_delete
  force_delete_warm_pool           = each.value.force_delete_warm_pool
  max_instance_lifetime            = each.value.max_instance_lifetime
  capacity_rebalance               = each.value.capacity_rebalance
  protect_from_scale_in            = each.value.protect_from_scale_in
  service_linked_role_arn          = each.value.service_linked_role_arn
  placement_group                  = each.value.placement_group
  wait_for_capacity_timeout        = each.value.wait_for_capacity_timeout
  min_elb_capacity                 = each.value.min_elb_capacity
  wait_for_elb_capacity            = each.value.wait_for_elb_capacity
  ignore_failed_scaling_activities = each.value.ignore_failed_scaling_activities

  target_group_arns = length(each.value.target_group_arns) > 0 ? each.value.target_group_arns : null

  dynamic "launch_template" {
    for_each = each.value.launch_template != null ? [each.value.launch_template] : []

    content {
      id      = launch_template.value.id
      name    = launch_template.value.name
      version = launch_template.value.version
    }
  }

  dynamic "mixed_instances_policy" {
    for_each = each.value.mixed_instances_policy != null ? [each.value.mixed_instances_policy] : []

    content {
      dynamic "instances_distribution" {
        for_each = mixed_instances_policy.value.instances_distribution != null ? [mixed_instances_policy.value.instances_distribution] : []

        content {
          on_demand_allocation_strategy            = instances_distribution.value.on_demand_allocation_strategy
          on_demand_base_capacity                  = instances_distribution.value.on_demand_base_capacity
          on_demand_percentage_above_base_capacity = instances_distribution.value.on_demand_percentage_above_base_capacity
          spot_allocation_strategy                 = instances_distribution.value.spot_allocation_strategy
          spot_instance_pools                      = instances_distribution.value.spot_instance_pools
          spot_max_price                           = instances_distribution.value.spot_max_price
        }
      }

      launch_template {
        launch_template_specification {
          launch_template_id   = mixed_instances_policy.value.launch_template.launch_template_specification.launch_template_id
          launch_template_name = mixed_instances_policy.value.launch_template.launch_template_specification.launch_template_name
          version              = mixed_instances_policy.value.launch_template.launch_template_specification.version
        }

        dynamic "override" {
          for_each = mixed_instances_policy.value.launch_template.override

          content {
            instance_type     = override.value.instance_type
            weighted_capacity = override.value.weighted_capacity

            dynamic "launch_template_specification" {
              for_each = override.value.launch_template_specification != null ? [override.value.launch_template_specification] : []

              content {
                launch_template_id   = launch_template_specification.value.launch_template_id
                launch_template_name = launch_template_specification.value.launch_template_name
                version              = launch_template_specification.value.version
              }
            }
          }
        }
      }
    }
  }

  dynamic "availability_zone_distribution" {
    for_each = each.value.availability_zone_distribution != null ? [each.value.availability_zone_distribution] : []

    content {
      capacity_distribution_strategy = availability_zone_distribution.value.capacity_distribution_strategy
    }
  }

  dynamic "capacity_reservation_specification" {
    for_each = each.value.capacity_reservation_specification != null ? [each.value.capacity_reservation_specification] : []

    content {
      capacity_reservation_preference = capacity_reservation_specification.value.capacity_reservation_preference

      dynamic "capacity_reservation_target" {
        for_each = capacity_reservation_specification.value.capacity_reservation_target != null ? [capacity_reservation_specification.value.capacity_reservation_target] : []

        content {
          capacity_reservation_ids                 = length(capacity_reservation_target.value.capacity_reservation_ids) > 0 ? capacity_reservation_target.value.capacity_reservation_ids : null
          capacity_reservation_resource_group_arns = length(capacity_reservation_target.value.capacity_reservation_resource_group_arns) > 0 ? capacity_reservation_target.value.capacity_reservation_resource_group_arns : null
        }
      }
    }
  }

  dynamic "instance_maintenance_policy" {
    for_each = each.value.instance_maintenance_policy != null ? [each.value.instance_maintenance_policy] : []

    content {
      min_healthy_percentage = instance_maintenance_policy.value.min_healthy_percentage
      max_healthy_percentage = instance_maintenance_policy.value.max_healthy_percentage
    }
  }

  dynamic "instance_lifecycle_policy" {
    for_each = each.value.instance_lifecycle_policy != null ? [each.value.instance_lifecycle_policy] : []

    content {
      dynamic "retention_triggers" {
        for_each = instance_lifecycle_policy.value.retention_triggers != null ? [instance_lifecycle_policy.value.retention_triggers] : []

        content {
          terminate_hook_abandon = retention_triggers.value.terminate_hook_abandon
        }
      }
    }
  }

  dynamic "instance_refresh" {
    for_each = each.value.instance_refresh != null ? [each.value.instance_refresh] : []

    content {
      strategy = instance_refresh.value.strategy
      triggers = length(instance_refresh.value.triggers) > 0 ? instance_refresh.value.triggers : null

      dynamic "preferences" {
        for_each = instance_refresh.value.preferences != null ? [instance_refresh.value.preferences] : []

        content {
          auto_rollback                = preferences.value.auto_rollback
          checkpoint_delay             = preferences.value.checkpoint_delay
          checkpoint_percentages       = length(preferences.value.checkpoint_percentages) > 0 ? preferences.value.checkpoint_percentages : null
          instance_warmup              = preferences.value.instance_warmup
          max_healthy_percentage       = preferences.value.max_healthy_percentage
          min_healthy_percentage       = preferences.value.min_healthy_percentage
          scale_in_protected_instances = preferences.value.scale_in_protected_instances
          skip_matching                = preferences.value.skip_matching
          standby_instances            = preferences.value.standby_instances

          dynamic "alarm_specification" {
            for_each = preferences.value.alarm_specification != null ? [preferences.value.alarm_specification] : []

            content {
              alarms = alarm_specification.value.alarms
            }
          }
        }
      }
    }
  }

  dynamic "warm_pool" {
    for_each = each.value.warm_pool != null ? [each.value.warm_pool] : []

    content {
      pool_state                  = warm_pool.value.pool_state
      min_size                    = warm_pool.value.min_size
      max_group_prepared_capacity = warm_pool.value.max_group_prepared_capacity

      dynamic "instance_reuse_policy" {
        for_each = warm_pool.value.instance_reuse_policy != null ? [warm_pool.value.instance_reuse_policy] : []

        content {
          reuse_on_scale_in = instance_reuse_policy.value.reuse_on_scale_in
        }
      }
    }
  }

  dynamic "tag" {
    for_each = merge(each.value.tags, each.value.name != null ? { Name = each.value.name } : {})

    content {
      key                 = tag.key
      value               = tag.value
      propagate_at_launch = each.value.propagate_tags_at_launch
    }
  }
}

locals {
  policies = merge([
    for group_key, group in var.autoscaling_groups : {
      for policy_key, policy in group.policies : "${group_key}.${policy_key}" => merge(policy, { group_key = group_key })
    }
  ]...)

  schedules = merge([
    for group_key, group in var.autoscaling_groups : {
      for schedule_key, schedule in group.schedules : "${group_key}.${schedule_key}" => merge(schedule, { group_key = group_key })
    }
  ]...)

  lifecycle_hooks = merge([
    for group_key, group in var.autoscaling_groups : {
      for hook_key, hook in group.lifecycle_hooks : "${group_key}.${hook_key}" => merge(hook, { group_key = group_key })
    }
  ]...)
}

resource "aws_autoscaling_policy" "policy" {
  for_each = local.policies

  name                      = each.value.name
  autoscaling_group_name    = aws_autoscaling_group.group[each.value.group_key].name
  policy_type               = each.value.policy_type
  adjustment_type           = each.value.adjustment_type
  scaling_adjustment        = each.value.scaling_adjustment
  cooldown                  = each.value.cooldown
  estimated_instance_warmup = each.value.estimated_instance_warmup
  metric_aggregation_type   = each.value.metric_aggregation_type
  min_adjustment_magnitude  = each.value.min_adjustment_magnitude
  enabled                   = each.value.enabled

  dynamic "target_tracking_configuration" {
    for_each = each.value.target_tracking_configuration != null ? [each.value.target_tracking_configuration] : []

    content {
      target_value     = target_tracking_configuration.value.target_value
      disable_scale_in = target_tracking_configuration.value.disable_scale_in

      dynamic "predefined_metric_specification" {
        for_each = target_tracking_configuration.value.predefined_metric_specification != null ? [target_tracking_configuration.value.predefined_metric_specification] : []

        content {
          predefined_metric_type = predefined_metric_specification.value.predefined_metric_type
          resource_label         = predefined_metric_specification.value.resource_label
        }
      }

      dynamic "customized_metric_specification" {
        for_each = target_tracking_configuration.value.customized_metric_specification != null ? [target_tracking_configuration.value.customized_metric_specification] : []

        content {
          metric_name = customized_metric_specification.value.metric_name
          namespace   = customized_metric_specification.value.namespace
          statistic   = customized_metric_specification.value.statistic
          period      = customized_metric_specification.value.period
          unit        = customized_metric_specification.value.unit

          dynamic "metric_dimension" {
            for_each = customized_metric_specification.value.metric_dimension

            content {
              name  = metric_dimension.value.name
              value = metric_dimension.value.value
            }
          }
        }
      }
    }
  }

  dynamic "step_adjustment" {
    for_each = each.value.step_adjustments

    content {
      metric_interval_lower_bound = step_adjustment.value.metric_interval_lower_bound
      metric_interval_upper_bound = step_adjustment.value.metric_interval_upper_bound
      scaling_adjustment          = step_adjustment.value.scaling_adjustment
    }
  }
}

resource "aws_autoscaling_schedule" "schedule" {
  for_each = local.schedules

  scheduled_action_name  = each.value.scheduled_action_name
  autoscaling_group_name = aws_autoscaling_group.group[each.value.group_key].name
  min_size               = each.value.min_size
  max_size               = each.value.max_size
  desired_capacity       = each.value.desired_capacity
  start_time             = each.value.start_time
  end_time               = each.value.end_time
  recurrence             = each.value.recurrence
  time_zone              = each.value.time_zone
}

resource "aws_autoscaling_lifecycle_hook" "lifecycle_hook" {
  for_each = local.lifecycle_hooks

  name                    = each.value.name
  autoscaling_group_name  = aws_autoscaling_group.group[each.value.group_key].name
  lifecycle_transition    = each.value.lifecycle_transition
  heartbeat_timeout       = each.value.heartbeat_timeout
  default_result          = each.value.default_result
  notification_target_arn = each.value.notification_target_arn
  role_arn                = each.value.role_arn
  notification_metadata   = each.value.notification_metadata
}
