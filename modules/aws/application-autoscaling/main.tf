resource "aws_appautoscaling_target" "target" {
  for_each = var.scalable_targets

  min_capacity       = each.value.min_capacity
  max_capacity       = each.value.max_capacity
  resource_id        = each.value.resource_id
  scalable_dimension = each.value.scalable_dimension
  service_namespace  = each.value.service_namespace
  role_arn           = each.value.role_arn

  dynamic "suspended_state" {
    for_each = each.value.suspended_state != null ? [each.value.suspended_state] : []

    content {
      dynamic_scaling_in_suspended  = suspended_state.value.dynamic_scaling_in_suspended
      dynamic_scaling_out_suspended = suspended_state.value.dynamic_scaling_out_suspended
      scheduled_scaling_suspended   = suspended_state.value.scheduled_scaling_suspended
    }
  }

  tags = each.value.tags
}

locals {
  policies = merge([
    for target_key, target in var.scalable_targets : {
      for policy_key, policy in target.policies : "${target_key}.${policy_key}" => merge(policy, {
        target_key = target_key
        policy_type = policy.policy_type != null ? policy.policy_type : (
          policy.target_tracking_scaling_policy_configuration != null ? "TargetTrackingScaling" : "StepScaling"
        )
      })
    }
  ]...)

  scheduled_actions = merge([
    for target_key, target in var.scalable_targets : {
      for action_key, action in target.scheduled_actions : "${target_key}.${action_key}" => merge(action, { target_key = target_key })
    }
  ]...)
}

resource "aws_appautoscaling_policy" "policy" {
  for_each = local.policies

  name               = each.value.name
  policy_type        = each.value.policy_type
  resource_id        = aws_appautoscaling_target.target[each.value.target_key].resource_id
  scalable_dimension = aws_appautoscaling_target.target[each.value.target_key].scalable_dimension
  service_namespace  = aws_appautoscaling_target.target[each.value.target_key].service_namespace

  dynamic "step_scaling_policy_configuration" {
    for_each = each.value.step_scaling_policy_configuration != null ? [each.value.step_scaling_policy_configuration] : []

    content {
      adjustment_type          = step_scaling_policy_configuration.value.adjustment_type
      cooldown                 = step_scaling_policy_configuration.value.cooldown
      metric_aggregation_type  = step_scaling_policy_configuration.value.metric_aggregation_type
      min_adjustment_magnitude = step_scaling_policy_configuration.value.min_adjustment_magnitude

      dynamic "step_adjustment" {
        for_each = step_scaling_policy_configuration.value.step_adjustments

        content {
          metric_interval_lower_bound = step_adjustment.value.metric_interval_lower_bound
          metric_interval_upper_bound = step_adjustment.value.metric_interval_upper_bound
          scaling_adjustment          = step_adjustment.value.scaling_adjustment
        }
      }
    }
  }

  dynamic "target_tracking_scaling_policy_configuration" {
    for_each = each.value.target_tracking_scaling_policy_configuration != null ? [each.value.target_tracking_scaling_policy_configuration] : []

    content {
      target_value       = target_tracking_scaling_policy_configuration.value.target_value
      disable_scale_in   = target_tracking_scaling_policy_configuration.value.disable_scale_in
      scale_in_cooldown  = target_tracking_scaling_policy_configuration.value.scale_in_cooldown
      scale_out_cooldown = target_tracking_scaling_policy_configuration.value.scale_out_cooldown

      dynamic "predefined_metric_specification" {
        for_each = target_tracking_scaling_policy_configuration.value.predefined_metric_specification != null ? [target_tracking_scaling_policy_configuration.value.predefined_metric_specification] : []

        content {
          predefined_metric_type = predefined_metric_specification.value.predefined_metric_type
          resource_label         = predefined_metric_specification.value.resource_label
        }
      }

      dynamic "customized_metric_specification" {
        for_each = target_tracking_scaling_policy_configuration.value.customized_metric_specification != null ? [target_tracking_scaling_policy_configuration.value.customized_metric_specification] : []

        content {
          metric_name = customized_metric_specification.value.metric_name
          namespace   = customized_metric_specification.value.namespace
          statistic   = customized_metric_specification.value.statistic
          unit        = customized_metric_specification.value.unit

          dynamic "dimensions" {
            for_each = customized_metric_specification.value.dimensions

            content {
              name  = dimensions.value.name
              value = dimensions.value.value
            }
          }
        }
      }
    }
  }
}

resource "aws_appautoscaling_scheduled_action" "scheduled_action" {
  for_each = local.scheduled_actions

  name               = each.value.name
  resource_id        = aws_appautoscaling_target.target[each.value.target_key].resource_id
  scalable_dimension = aws_appautoscaling_target.target[each.value.target_key].scalable_dimension
  service_namespace  = aws_appautoscaling_target.target[each.value.target_key].service_namespace
  schedule           = each.value.schedule
  timezone           = each.value.timezone
  start_time         = each.value.start_time
  end_time           = each.value.end_time

  scalable_target_action {
    min_capacity = each.value.scalable_target_action.min_capacity
    max_capacity = each.value.scalable_target_action.max_capacity
  }
}
