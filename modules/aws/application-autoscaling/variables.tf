variable "scalable_targets" {
  description = "Map of Application Auto Scaling scalable targets keyed by an arbitrary identifier. Each entry creates one aws_appautoscaling_target plus nested scaling policies and scheduled actions."
  type = map(object({
    min_capacity       = number
    max_capacity       = number
    service_namespace  = string
    scalable_dimension = string
    resource_id        = string
    role_arn           = optional(string)

    suspended_state = optional(object({
      dynamic_scaling_in_suspended  = optional(bool)
      dynamic_scaling_out_suspended = optional(bool)
      scheduled_scaling_suspended   = optional(bool)
    }))

    tags = optional(map(string), {})

    policies = optional(map(object({
      name        = string
      policy_type = optional(string)

      step_scaling_policy_configuration = optional(object({
        adjustment_type          = optional(string)
        cooldown                 = optional(number)
        metric_aggregation_type  = optional(string)
        min_adjustment_magnitude = optional(number)

        step_adjustments = optional(list(object({
          metric_interval_lower_bound = optional(string)
          metric_interval_upper_bound = optional(string)
          scaling_adjustment          = number
        })), [])
      }))

      target_tracking_scaling_policy_configuration = optional(object({
        target_value       = number
        disable_scale_in   = optional(bool)
        scale_in_cooldown  = optional(number)
        scale_out_cooldown = optional(number)

        predefined_metric_specification = optional(object({
          predefined_metric_type = string
          resource_label         = optional(string)
        }))

        customized_metric_specification = optional(object({
          metric_name = string
          namespace   = string
          statistic   = string
          unit        = optional(string)

          dimensions = optional(list(object({
            name  = string
            value = string
          })), [])
        }))
      }))
    })), {})

    scheduled_actions = optional(map(object({
      name       = string
      schedule   = string
      timezone   = optional(string)
      start_time = optional(string)
      end_time   = optional(string)

      scalable_target_action = object({
        min_capacity = optional(string)
        max_capacity = optional(string)
      })
    })), {})
  }))
  default = {}

  validation {
    condition = alltrue([
      for t in var.scalable_targets :
      length(trimspace(t.service_namespace)) > 0 &&
      length(trimspace(t.scalable_dimension)) > 0 &&
      length(trimspace(t.resource_id)) > 0 &&
      (t.role_arn == null || length(trimspace(t.role_arn)) > 0)
    ])
    error_message = "service_namespace, scalable_dimension and resource_id must be non-empty; role_arn, when set, must be non-empty."
  }

  validation {
    condition     = alltrue([for t in var.scalable_targets : t.min_capacity >= 0 && t.max_capacity >= 1 && t.min_capacity <= t.max_capacity])
    error_message = "min_capacity must be non-negative, max_capacity at least 1, and min_capacity not above max_capacity."
  }

  validation {
    condition = alltrue([
      for tk, t in var.scalable_targets :
      !strcontains(tk, ".") &&
      alltrue([for pk in keys(t.policies) : !strcontains(pk, ".")]) &&
      alltrue([for sk in keys(t.scheduled_actions) : !strcontains(sk, ".")])
    ])
    error_message = "Target, policy and scheduled action map keys must not contain '.' (flattened resource keys use '.' as the separator)."
  }

  validation {
    condition = alltrue([
      for t in var.scalable_targets : alltrue([for k in keys(t.tags) : length(trimspace(k)) > 0])
    ])
    error_message = "Tag keys must be non-empty."
  }

  validation {
    condition = alltrue([
      for t in var.scalable_targets : alltrue([
        for pk, p in t.policies :
        length(trimspace(p.name)) > 0 && length(p.name) <= 255 &&
        alltrue([for ok, o in t.policies : pk == ok || lower(p.name) != lower(o.name)])
      ])
    ])
    error_message = "Policy names must be 1-255 characters and unique within a scalable target (case-insensitive)."
  }

  validation {
    condition = alltrue([
      for t in var.scalable_targets : alltrue([
        for p in t.policies :
        (p.step_scaling_policy_configuration != null) != (p.target_tracking_scaling_policy_configuration != null) &&
        (p.policy_type == null || (
          contains(["StepScaling", "TargetTrackingScaling"], p.policy_type) &&
          (p.policy_type != "StepScaling" || p.step_scaling_policy_configuration != null) &&
          (p.policy_type != "TargetTrackingScaling" || p.target_tracking_scaling_policy_configuration != null)
        ))
      ])
    ])
    error_message = "Each policy sets exactly one of step_scaling_policy_configuration or target_tracking_scaling_policy_configuration; policy_type, when set, is StepScaling or TargetTrackingScaling and must match the configured block (it is inferred when unset)."
  }

  validation {
    condition = alltrue([
      for t in var.scalable_targets : alltrue([
        for p in t.policies : p.step_scaling_policy_configuration == null || (
          (p.step_scaling_policy_configuration.adjustment_type == null || contains(["ChangeInCapacity", "ExactCapacity", "PercentChangeInCapacity"], p.step_scaling_policy_configuration.adjustment_type)) &&
          (p.step_scaling_policy_configuration.cooldown == null || p.step_scaling_policy_configuration.cooldown >= 0) &&
          (p.step_scaling_policy_configuration.metric_aggregation_type == null || contains(["Minimum", "Maximum", "Average"], p.step_scaling_policy_configuration.metric_aggregation_type)) &&
          (p.step_scaling_policy_configuration.min_adjustment_magnitude == null || p.step_scaling_policy_configuration.min_adjustment_magnitude >= 1) &&
          alltrue([
            for a in p.step_scaling_policy_configuration.step_adjustments :
            a.scaling_adjustment != 0 &&
            floor(a.scaling_adjustment) == a.scaling_adjustment &&
            (a.metric_interval_lower_bound == null || can(tonumber(a.metric_interval_lower_bound))) &&
            (a.metric_interval_upper_bound == null || can(tonumber(a.metric_interval_upper_bound))) &&
            (a.metric_interval_lower_bound == null || a.metric_interval_upper_bound == null || try(tonumber(a.metric_interval_lower_bound) < tonumber(a.metric_interval_upper_bound), false))
          ])
        )
      ])
    ])
    error_message = "Step scaling: adjustment_type is ChangeInCapacity, ExactCapacity or PercentChangeInCapacity; metric_aggregation_type is Minimum, Maximum or Average; cooldown is non-negative; min_adjustment_magnitude is at least 1; adjustments are non-zero integers; bounds are numeric and the lower bound is below the upper bound."
  }

  validation {
    condition = alltrue([
      for t in var.scalable_targets : alltrue([
        for p in t.policies : p.target_tracking_scaling_policy_configuration == null || (
          p.target_tracking_scaling_policy_configuration.target_value > 0 &&
          (p.target_tracking_scaling_policy_configuration.scale_in_cooldown == null || p.target_tracking_scaling_policy_configuration.scale_in_cooldown >= 0) &&
          (p.target_tracking_scaling_policy_configuration.scale_out_cooldown == null || p.target_tracking_scaling_policy_configuration.scale_out_cooldown >= 0) &&
          ((p.target_tracking_scaling_policy_configuration.predefined_metric_specification != null ? 1 : 0) + (p.target_tracking_scaling_policy_configuration.customized_metric_specification != null ? 1 : 0)) == 1 &&
          (p.target_tracking_scaling_policy_configuration.predefined_metric_specification == null || (
            length(trimspace(p.target_tracking_scaling_policy_configuration.predefined_metric_specification.predefined_metric_type)) > 0 &&
            (p.target_tracking_scaling_policy_configuration.predefined_metric_specification.resource_label == null || (length(trimspace(p.target_tracking_scaling_policy_configuration.predefined_metric_specification.resource_label)) > 0 && length(p.target_tracking_scaling_policy_configuration.predefined_metric_specification.resource_label) <= 1023)) &&
            (p.target_tracking_scaling_policy_configuration.predefined_metric_specification.predefined_metric_type != "ALBRequestCountPerTarget" || (p.target_tracking_scaling_policy_configuration.predefined_metric_specification.resource_label != null && length(trimspace(p.target_tracking_scaling_policy_configuration.predefined_metric_specification.resource_label)) > 0))
          )) &&
          (p.target_tracking_scaling_policy_configuration.customized_metric_specification == null || (
            length(trimspace(p.target_tracking_scaling_policy_configuration.customized_metric_specification.metric_name)) > 0 &&
            length(trimspace(p.target_tracking_scaling_policy_configuration.customized_metric_specification.namespace)) > 0 &&
            contains(["Average", "Minimum", "Maximum", "SampleCount", "Sum"], p.target_tracking_scaling_policy_configuration.customized_metric_specification.statistic) &&
            alltrue([
              for d in p.target_tracking_scaling_policy_configuration.customized_metric_specification.dimensions :
              length(trimspace(d.name)) > 0 && length(trimspace(d.value)) > 0
            ])
          ))
        )
      ])
    ])
    error_message = "Target tracking: target_value must be positive, cooldowns non-negative, exactly one metric specification (predefined or customized), ALBRequestCountPerTarget needs a non-empty resource_label of at most 1023 characters, and a customized metric needs metric_name, namespace, a valid statistic (Average, Minimum, Maximum, SampleCount, Sum) and non-empty dimensions."
  }

  validation {
    condition = alltrue([
      for t in var.scalable_targets : alltrue([
        for sk, s in t.scheduled_actions :
        length(trimspace(s.name)) > 0 && length(s.name) <= 255 &&
        length(trimspace(s.schedule)) > 0 &&
        (s.timezone == null || length(trimspace(s.timezone)) > 0) &&
        (s.scalable_target_action.min_capacity != null || s.scalable_target_action.max_capacity != null) &&
        (s.scalable_target_action.min_capacity == null || (can(tonumber(s.scalable_target_action.min_capacity)) && try(tonumber(s.scalable_target_action.min_capacity) >= 0 && tonumber(s.scalable_target_action.min_capacity) == floor(tonumber(s.scalable_target_action.min_capacity)), false))) &&
        (s.scalable_target_action.max_capacity == null || (can(tonumber(s.scalable_target_action.max_capacity)) && try(tonumber(s.scalable_target_action.max_capacity) >= 0 && tonumber(s.scalable_target_action.max_capacity) == floor(tonumber(s.scalable_target_action.max_capacity)), false))) &&
        (s.scalable_target_action.min_capacity == null || s.scalable_target_action.max_capacity == null || try(tonumber(s.scalable_target_action.min_capacity) <= tonumber(s.scalable_target_action.max_capacity), false)) &&
        alltrue([for ok, o in t.scheduled_actions : sk == ok || lower(s.name) != lower(o.name)])
      ])
    ])
    error_message = "Scheduled actions need a 1-255 character name (unique within the target, case-insensitive), a non-empty schedule and timezone, at least one capacity in scalable_target_action, integer non-negative capacities, and min_capacity not above max_capacity."
  }
}
