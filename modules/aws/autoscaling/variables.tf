variable "autoscaling_groups" {
  description = "Map of EC2 Auto Scaling groups keyed by an arbitrary identifier. Each entry creates one aws_autoscaling_group plus nested scaling policies, scheduled actions and lifecycle hooks."
  type = map(object({
    name             = optional(string)
    name_prefix      = optional(string)
    min_size         = number
    max_size         = number
    desired_capacity = optional(number)

    vpc_zone_identifier = optional(list(string), [])
    availability_zones  = optional(list(string), [])

    launch_template = optional(object({
      id      = optional(string)
      name    = optional(string)
      version = optional(string, "$Default")
    }))

    mixed_instances_policy = optional(object({
      launch_template = object({
        launch_template_specification = object({
          launch_template_id   = optional(string)
          launch_template_name = optional(string)
          version              = optional(string, "$Default")
        })
        override = optional(list(object({
          instance_type     = string
          weighted_capacity = optional(string)
          launch_template_specification = optional(object({
            launch_template_id   = optional(string)
            launch_template_name = optional(string)
            version              = optional(string, "$Default")
          }))
        })), [])
      })
      instances_distribution = optional(object({
        on_demand_allocation_strategy            = optional(string)
        on_demand_base_capacity                  = optional(number)
        on_demand_percentage_above_base_capacity = optional(number)
        spot_allocation_strategy                 = optional(string)
        spot_instance_pools                      = optional(number)
        spot_max_price                           = optional(string)
      }))
    }))

    health_check_type         = optional(string)
    health_check_grace_period = optional(number)
    default_cooldown          = optional(number)
    default_instance_warmup   = optional(number)

    termination_policies = optional(list(string), [])
    suspended_processes  = optional(list(string), [])
    enabled_metrics      = optional(list(string), [])
    metrics_granularity  = optional(string, "1Minute")

    force_delete                     = optional(bool)
    force_delete_warm_pool           = optional(bool)
    max_instance_lifetime            = optional(number)
    capacity_rebalance               = optional(bool)
    protect_from_scale_in            = optional(bool)
    service_linked_role_arn          = optional(string)
    placement_group                  = optional(string)
    wait_for_capacity_timeout        = optional(string)
    min_elb_capacity                 = optional(number)
    wait_for_elb_capacity            = optional(number)
    ignore_failed_scaling_activities = optional(bool)

    target_group_arns = optional(list(string), [])

    tags                     = optional(map(string), {})
    propagate_tags_at_launch = optional(bool, true)

    availability_zone_distribution = optional(object({
      capacity_distribution_strategy = string
    }))

    capacity_reservation_specification = optional(object({
      capacity_reservation_preference = optional(string)
      capacity_reservation_target = optional(object({
        capacity_reservation_ids                 = optional(list(string), [])
        capacity_reservation_resource_group_arns = optional(list(string), [])
      }))
    }))

    instance_maintenance_policy = optional(object({
      min_healthy_percentage = number
      max_healthy_percentage = number
    }))

    instance_lifecycle_policy = optional(object({
      retention_triggers = optional(object({
        terminate_hook_abandon = optional(string)
      }))
    }))

    instance_refresh = optional(object({
      strategy = string
      triggers = optional(list(string), [])
      preferences = optional(object({
        auto_rollback                = optional(bool)
        checkpoint_delay             = optional(number)
        checkpoint_percentages       = optional(list(number), [])
        instance_warmup              = optional(number)
        max_healthy_percentage       = optional(number)
        min_healthy_percentage       = optional(number)
        scale_in_protected_instances = optional(string)
        skip_matching                = optional(bool)
        standby_instances            = optional(string)
        alarm_specification = optional(object({
          alarms = list(string)
        }))
      }))
    }))

    warm_pool = optional(object({
      pool_state                  = optional(string)
      min_size                    = optional(number)
      max_group_prepared_capacity = optional(number)
      instance_reuse_policy = optional(object({
        reuse_on_scale_in = optional(bool)
      }))
    }))

    policies = optional(map(object({
      name                      = string
      policy_type               = optional(string)
      adjustment_type           = optional(string)
      scaling_adjustment        = optional(number)
      cooldown                  = optional(number)
      estimated_instance_warmup = optional(number)
      metric_aggregation_type   = optional(string)
      min_adjustment_magnitude  = optional(number)
      enabled                   = optional(bool)

      target_tracking_configuration = optional(object({
        disable_scale_in = optional(bool)
        target_value     = number
        predefined_metric_specification = optional(object({
          predefined_metric_type = string
          resource_label         = optional(string)
        }))
        customized_metric_specification = optional(object({
          metric_name = string
          namespace   = string
          statistic   = string
          period      = optional(number)
          unit        = optional(string)
          metric_dimension = optional(list(object({
            name  = string
            value = string
          })), [])
        }))
      }))

      step_adjustments = optional(list(object({
        metric_interval_lower_bound = optional(string)
        metric_interval_upper_bound = optional(string)
        scaling_adjustment          = number
      })), [])
    })), {})

    schedules = optional(map(object({
      scheduled_action_name = string
      min_size              = optional(number)
      max_size              = optional(number)
      desired_capacity      = optional(number)
      start_time            = optional(string)
      end_time              = optional(string)
      recurrence            = optional(string)
      time_zone             = optional(string)
    })), {})

    lifecycle_hooks = optional(map(object({
      name                    = string
      lifecycle_transition    = string
      heartbeat_timeout       = optional(number)
      default_result          = optional(string)
      notification_target_arn = optional(string)
      role_arn                = optional(string)
      notification_metadata   = optional(string)
    })), {})
  }))
  default = {}

  validation {
    condition     = alltrue([for g in var.autoscaling_groups : (g.name == null) != (g.name_prefix == null)])
    error_message = "Each Auto Scaling group must set exactly one of name or name_prefix."
  }

  validation {
    condition = alltrue([
      for g in var.autoscaling_groups :
      (g.name == null || (length(trimspace(g.name)) > 0 && length(g.name) <= 255)) &&
      (g.name_prefix == null || (length(trimspace(g.name_prefix)) > 0 && length(g.name_prefix) <= 229))
    ])
    error_message = "Auto Scaling group name must be 1-255 characters and name_prefix 1-229 characters (the generated suffix keeps the name within 255)."
  }

  validation {
    condition = alltrue([
      for gk, g in var.autoscaling_groups :
      !strcontains(gk, ".") &&
      alltrue([for pk in keys(g.policies) : !strcontains(pk, ".")]) &&
      alltrue([for sk in keys(g.schedules) : !strcontains(sk, ".")]) &&
      alltrue([for hk in keys(g.lifecycle_hooks) : !strcontains(hk, ".")])
    ])
    error_message = "Group, policy, schedule and lifecycle hook map keys must not contain '.' (flattened resource keys use '.' as the separator)."
  }

  validation {
    condition = alltrue([
      for g in var.autoscaling_groups :
      g.min_size >= 0 && g.max_size >= 0 && g.min_size <= g.max_size &&
      (g.desired_capacity == null || (g.desired_capacity >= g.min_size && g.desired_capacity <= g.max_size))
    ])
    error_message = "min_size and max_size must be non-negative with min_size <= max_size; desired_capacity, when set, must be within [min_size, max_size]."
  }

  validation {
    condition = alltrue([
      for g in var.autoscaling_groups :
      (length(g.vpc_zone_identifier) > 0) != (length(g.availability_zones) > 0) &&
      alltrue([for s in g.vpc_zone_identifier : length(trimspace(s)) > 0]) &&
      alltrue([for z in g.availability_zones : length(trimspace(z)) > 0])
    ])
    error_message = "Set exactly one of vpc_zone_identifier or availability_zones, with non-empty entries."
  }

  validation {
    condition = alltrue([
      for g in var.autoscaling_groups :
      (g.launch_template != null) != (g.mixed_instances_policy != null)
    ])
    error_message = "Set exactly one of launch_template or mixed_instances_policy (launch_configuration is not supported)."
  }

  validation {
    condition = alltrue([
      for g in var.autoscaling_groups :
      g.launch_template == null || (
        (g.launch_template.id == null) != (g.launch_template.name == null) &&
        (g.launch_template.id == null || can(regex("^lt-[0-9a-z]+$", g.launch_template.id))) &&
        (g.launch_template.name == null || can(regex("^[0-9A-Za-z()./_-]+$", g.launch_template.name))) &&
        length(trimspace(g.launch_template.version)) > 0
      )
    ])
    error_message = "launch_template needs exactly one of id or name, a valid id/name form, and a non-empty version (defaults to $Default)."
  }

  validation {
    condition = alltrue([
      for g in var.autoscaling_groups : g.mixed_instances_policy == null || (
        (g.mixed_instances_policy.launch_template.launch_template_specification.launch_template_id == null) !=
        (g.mixed_instances_policy.launch_template.launch_template_specification.launch_template_name == null) &&
        length(trimspace(g.mixed_instances_policy.launch_template.launch_template_specification.version)) > 0 &&
        alltrue([
          for o in g.mixed_instances_policy.launch_template.override :
          length(trimspace(o.instance_type)) > 0 &&
          (o.launch_template_specification == null || (
            (o.launch_template_specification.launch_template_id == null) !=
            (o.launch_template_specification.launch_template_name == null) &&
            length(trimspace(o.launch_template_specification.version)) > 0
          ))
        ])
      )
    ])
    error_message = "mixed_instances_policy launch template specifications need exactly one of id or name and a non-empty version; every override needs an instance_type and, if it overrides the template, exactly one id or name."
  }

  validation {
    condition = alltrue([
      for g in var.autoscaling_groups : g.mixed_instances_policy == null || g.mixed_instances_policy.instances_distribution == null || (
        (g.mixed_instances_policy.instances_distribution.on_demand_allocation_strategy == null || contains(["prioritized", "lowest-price"], g.mixed_instances_policy.instances_distribution.on_demand_allocation_strategy)) &&
        (g.mixed_instances_policy.instances_distribution.spot_allocation_strategy == null || contains(["lowest-price", "capacity-optimized", "capacity-optimized-prioritized", "price-capacity-optimized"], g.mixed_instances_policy.instances_distribution.spot_allocation_strategy)) &&
        (g.mixed_instances_policy.instances_distribution.on_demand_percentage_above_base_capacity == null || (g.mixed_instances_policy.instances_distribution.on_demand_percentage_above_base_capacity >= 0 && g.mixed_instances_policy.instances_distribution.on_demand_percentage_above_base_capacity <= 100)) &&
        (g.mixed_instances_policy.instances_distribution.on_demand_base_capacity == null || g.mixed_instances_policy.instances_distribution.on_demand_base_capacity >= 0) &&
        (g.mixed_instances_policy.instances_distribution.spot_instance_pools == null || (g.mixed_instances_policy.instances_distribution.spot_instance_pools >= 0 && g.mixed_instances_policy.instances_distribution.spot_instance_pools <= 20))
      )
    ])
    error_message = "instances_distribution accepts prioritized/lowest-price on-demand sizing, the four Spot allocation strategies, 0-100 on-demand percentage, non-negative base capacity, and 0-20 Spot pools."
  }

  validation {
    condition = alltrue([
      for g in var.autoscaling_groups :
      g.health_check_type == null || contains(["EC2", "ELB"], g.health_check_type)
    ])
    error_message = "health_check_type must be EC2 or ELB."
  }

  validation {
    condition = alltrue([
      for g in var.autoscaling_groups :
      g.metrics_granularity == "1Minute" &&
      (g.health_check_grace_period == null || g.health_check_grace_period >= 0) &&
      (g.default_cooldown == null || g.default_cooldown >= 0) &&
      (g.default_instance_warmup == null || g.default_instance_warmup >= 0) &&
      (g.max_instance_lifetime == null || g.max_instance_lifetime >= 0) &&
      (g.min_elb_capacity == null || g.min_elb_capacity >= 0) &&
      (g.wait_for_elb_capacity == null || g.wait_for_elb_capacity >= 0)
    ])
    error_message = "metrics_granularity must be 1Minute; grace period, cooldowns, warmup, lifetime and ELB capacities must be non-negative."
  }

  validation {
    condition = alltrue([
      for g in var.autoscaling_groups : alltrue([
        for p in g.termination_policies :
        contains(["OldestInstance", "NewestInstance", "OldestLaunchConfiguration", "ClosestToNextInstanceHour", "OldestLaunchTemplate", "AllocationStrategy", "Default"], p) || can(regex("^arn:aws[a-zA-Z-]*:lambda:", p))
      ])
    ])
    error_message = "termination_policies entries must be a known policy name or a Lambda function ARN."
  }

  validation {
    condition = alltrue([
      for g in var.autoscaling_groups : alltrue([
        for p in g.suspended_processes :
        contains(["Launch", "Terminate", "HealthCheck", "ReplaceUnhealthy", "AZRebalance", "AlarmNotification", "ScheduledActions", "AddToLoadBalancer", "InstanceRefresh"], p)
      ])
    ])
    error_message = "suspended_processes entries must be one of Launch, Terminate, HealthCheck, ReplaceUnhealthy, AZRebalance, AlarmNotification, ScheduledActions, AddToLoadBalancer or InstanceRefresh."
  }

  validation {
    condition = alltrue([
      for g in var.autoscaling_groups : alltrue([for t in g.target_group_arns : length(trimspace(t)) > 0]) && alltrue([for k in keys(g.tags) : length(trimspace(k)) > 0])
    ])
    error_message = "target_group_arns and tag keys must be non-empty."
  }

  validation {
    condition = alltrue([
      for g in var.autoscaling_groups : g.availability_zone_distribution == null || contains(["balanced-only", "balanced-best-effort", "reservations-then-balanced"], g.availability_zone_distribution.capacity_distribution_strategy)
    ])
    error_message = "availability_zone_distribution.capacity_distribution_strategy must be balanced-only, balanced-best-effort or reservations-then-balanced."
  }

  validation {
    condition = alltrue([
      for g in var.autoscaling_groups : g.capacity_reservation_specification == null || (
        (g.capacity_reservation_specification.capacity_reservation_preference == null || contains(["default", "capacity-reservations-only", "capacity-reservations-first", "none"], g.capacity_reservation_specification.capacity_reservation_preference)) &&
        (g.capacity_reservation_specification.capacity_reservation_target == null || (
          (length(g.capacity_reservation_specification.capacity_reservation_target.capacity_reservation_ids) > 0) !=
          (length(g.capacity_reservation_specification.capacity_reservation_target.capacity_reservation_resource_group_arns) > 0)
        ))
      )
    ])
    error_message = "capacity_reservation_specification accepts default/capacity-reservations-only/capacity-reservations-first/none; a target needs exactly one of reservation IDs or resource group ARNs."
  }

  validation {
    condition = alltrue([
      for g in var.autoscaling_groups : g.instance_maintenance_policy == null || (
        (g.instance_maintenance_policy.min_healthy_percentage == -1) == (g.instance_maintenance_policy.max_healthy_percentage == -1) &&
        (g.instance_maintenance_policy.min_healthy_percentage == -1 || (g.instance_maintenance_policy.min_healthy_percentage >= 0 && g.instance_maintenance_policy.min_healthy_percentage <= 100)) &&
        (g.instance_maintenance_policy.max_healthy_percentage == -1 || (g.instance_maintenance_policy.max_healthy_percentage >= 100 && g.instance_maintenance_policy.max_healthy_percentage <= 200)) &&
        (g.instance_maintenance_policy.min_healthy_percentage == -1 || g.instance_maintenance_policy.min_healthy_percentage <= g.instance_maintenance_policy.max_healthy_percentage)
      )
    ])
    error_message = "instance_maintenance_policy must set both percentages to -1 (policy removal) or use a 0-100 minimum and a 100-200 maximum, with the minimum not above the maximum."
  }

  validation {
    condition = alltrue([
      for g in var.autoscaling_groups : g.instance_lifecycle_policy == null || g.instance_lifecycle_policy.retention_triggers == null || g.instance_lifecycle_policy.retention_triggers.terminate_hook_abandon == null || contains(["retain", "terminate"], g.instance_lifecycle_policy.retention_triggers.terminate_hook_abandon)
    ])
    error_message = "instance_lifecycle_policy.retention_triggers.terminate_hook_abandon must be retain or terminate."
  }

  validation {
    condition = alltrue([
      for g in var.autoscaling_groups : g.instance_refresh == null || (
        g.instance_refresh.strategy == "Rolling" &&
        (g.instance_refresh.preferences == null || (
          (g.instance_refresh.preferences.min_healthy_percentage == null || (g.instance_refresh.preferences.min_healthy_percentage >= 0 && g.instance_refresh.preferences.min_healthy_percentage <= 100)) &&
          (g.instance_refresh.preferences.max_healthy_percentage == null || (g.instance_refresh.preferences.max_healthy_percentage >= 100 && g.instance_refresh.preferences.max_healthy_percentage <= 200)) &&
          (g.instance_refresh.preferences.min_healthy_percentage == null || g.instance_refresh.preferences.max_healthy_percentage == null || g.instance_refresh.preferences.min_healthy_percentage <= g.instance_refresh.preferences.max_healthy_percentage) &&
          (g.instance_refresh.preferences.checkpoint_delay == null || g.instance_refresh.preferences.checkpoint_delay >= 0) &&
          (g.instance_refresh.preferences.instance_warmup == null || g.instance_refresh.preferences.instance_warmup >= 0) &&
          alltrue([for p in g.instance_refresh.preferences.checkpoint_percentages : p >= 1 && p <= 100]) &&
          (g.instance_refresh.preferences.scale_in_protected_instances == null || contains(["Ignore", "Refresh", "Wait"], g.instance_refresh.preferences.scale_in_protected_instances)) &&
          (g.instance_refresh.preferences.standby_instances == null || contains(["Ignore", "Terminate", "Wait"], g.instance_refresh.preferences.standby_instances)) &&
          (g.instance_refresh.preferences.alarm_specification == null || length(g.instance_refresh.preferences.alarm_specification.alarms) > 0)
        ))
      )
    ])
    error_message = "instance_refresh strategy must be Rolling; percentages are 0-100/100-200, checkpoint percentages 1-100, delays non-negative, scale-in protected instances Ignore/Refresh/Wait, standby instances Ignore/Terminate/Wait, and alarm specifications need at least one alarm."
  }

  validation {
    condition = alltrue([
      for g in var.autoscaling_groups : g.warm_pool == null || (
        (g.warm_pool.pool_state == null || contains(["Stopped", "Running", "Hibernated"], g.warm_pool.pool_state)) &&
        (g.warm_pool.min_size == null || g.warm_pool.min_size >= 0) &&
        (g.warm_pool.max_group_prepared_capacity == null || g.warm_pool.max_group_prepared_capacity >= -1) &&
        (g.warm_pool.max_group_prepared_capacity == null || g.warm_pool.max_group_prepared_capacity == -1 || g.warm_pool.min_size == null || g.warm_pool.min_size <= g.warm_pool.max_group_prepared_capacity)
      )
    ])
    error_message = "warm_pool pool_state must be Stopped, Running or Hibernated; min_size must be non-negative and within max_group_prepared_capacity (-1 means unlimited)."
  }

  validation {
    condition = alltrue([
      for g in var.autoscaling_groups : alltrue([
        for k, p in g.policies :
        length(trimspace(p.name)) > 0 && length(p.name) <= 255 &&
        contains(["SimpleScaling", "StepScaling", "TargetTrackingScaling"], coalesce(p.policy_type, "SimpleScaling")) &&
        (p.cooldown == null || p.cooldown >= 0) &&
        (p.estimated_instance_warmup == null || p.estimated_instance_warmup >= 0) &&
        (p.metric_aggregation_type == null || contains(["Minimum", "Maximum", "Average"], p.metric_aggregation_type)) &&
        (p.min_adjustment_magnitude == null || p.min_adjustment_magnitude >= 1) &&
        (
          coalesce(p.policy_type, "SimpleScaling") != "SimpleScaling" || (
            p.adjustment_type != null && p.scaling_adjustment != null &&
            p.target_tracking_configuration == null && length(p.step_adjustments) == 0
          )
        ) &&
        (
          coalesce(p.policy_type, "SimpleScaling") != "StepScaling" || (
            p.adjustment_type != null && p.scaling_adjustment == null &&
            length(p.step_adjustments) > 0 && p.target_tracking_configuration == null
          )
        ) &&
        (
          coalesce(p.policy_type, "SimpleScaling") != "TargetTrackingScaling" || (
            p.adjustment_type == null && p.scaling_adjustment == null && length(p.step_adjustments) == 0 &&
            p.target_tracking_configuration != null &&
            p.target_tracking_configuration.target_value > 0 &&
            ((p.target_tracking_configuration.predefined_metric_specification != null ? 1 : 0) + (p.target_tracking_configuration.customized_metric_specification != null ? 1 : 0)) == 1
          )
        ) &&
        (
          p.target_tracking_configuration == null || p.target_tracking_configuration.predefined_metric_specification == null || (
            contains(["ASGAverageCPUUtilization", "ASGAverageNetworkIn", "ASGAverageNetworkOut", "ALBRequestCountPerTarget"], p.target_tracking_configuration.predefined_metric_specification.predefined_metric_type) &&
            (p.target_tracking_configuration.predefined_metric_specification.predefined_metric_type != "ALBRequestCountPerTarget" || p.target_tracking_configuration.predefined_metric_specification.resource_label != null)
          )
        ) &&
        (
          p.target_tracking_configuration == null || p.target_tracking_configuration.customized_metric_specification == null || (
            length(trimspace(p.target_tracking_configuration.customized_metric_specification.metric_name)) > 0 &&
            length(trimspace(p.target_tracking_configuration.customized_metric_specification.namespace)) > 0 &&
            length(trimspace(p.target_tracking_configuration.customized_metric_specification.statistic)) > 0 &&
            alltrue([for d in p.target_tracking_configuration.customized_metric_specification.metric_dimension : length(trimspace(d.name)) > 0 && length(trimspace(d.value)) > 0])
          )
        )
      ])
    ])
    error_message = "Scaling policies need a name, one of SimpleScaling/StepScaling/TargetTrackingScaling, and type-consistent settings: SimpleScaling requires adjustment_type and scaling_adjustment; StepScaling requires adjustment_type and step_adjustments; TargetTrackingScaling requires one target_tracking_configuration metric spec and no adjustment settings. ALBRequestCountPerTarget requires resource_label, and customized metrics need name, namespace, statistic and non-empty dimensions."
  }

  validation {
    condition = alltrue([
      for g in var.autoscaling_groups : alltrue([
        for pk, p in g.policies : alltrue([
          for ok, o in g.policies : pk == ok || lower(p.name) != lower(o.name)
        ])
      ])
    ])
    error_message = "Policy names must be unique within an Auto Scaling group (case-insensitive)."
  }

  validation {
    condition = alltrue([
      for g in var.autoscaling_groups : alltrue([
        for k, s in g.schedules :
        length(trimspace(s.scheduled_action_name)) > 0 && length(s.scheduled_action_name) <= 255 &&
        (s.min_size != null || s.max_size != null || s.desired_capacity != null) &&
        (s.min_size == null || s.min_size >= 0) &&
        (s.max_size == null || s.max_size >= 0) &&
        (s.min_size == null || s.max_size == null || s.min_size <= s.max_size) &&
        (s.desired_capacity == null || s.min_size == null || s.desired_capacity >= s.min_size) &&
        (s.desired_capacity == null || s.max_size == null || s.desired_capacity <= s.max_size)
      ])
    ])
    error_message = "Scheduled actions need a name, at least one of min_size/max_size/desired_capacity, non-negative sizes with min_size <= max_size, and desired_capacity within the bounds."
  }

  validation {
    condition = alltrue([
      for g in var.autoscaling_groups : alltrue([
        for sk, s in g.schedules : alltrue([
          for ok, o in g.schedules : sk == ok || lower(s.scheduled_action_name) != lower(o.scheduled_action_name)
        ])
      ])
    ])
    error_message = "Scheduled action names must be unique within an Auto Scaling group (case-insensitive)."
  }

  validation {
    condition = alltrue([
      for g in var.autoscaling_groups : alltrue([
        for k, h in g.lifecycle_hooks :
        length(trimspace(h.name)) > 0 && length(h.name) <= 255 &&
        can(regex("^[A-Za-z0-9\\-_/]+$", h.name)) &&
        contains(["autoscaling:EC2_INSTANCE_LAUNCHING", "autoscaling:EC2_INSTANCE_TERMINATING"], h.lifecycle_transition) &&
        (h.heartbeat_timeout == null || (h.heartbeat_timeout >= 30 && h.heartbeat_timeout <= 7200)) &&
        (h.default_result == null || contains(["CONTINUE", "ABANDON"], h.default_result)) &&
        ((h.notification_target_arn == null) == (h.role_arn == null)) &&
        (h.notification_metadata == null || (h.notification_target_arn != null && h.role_arn != null))
      ])
    ])
    error_message = "Lifecycle hooks need a name (alphanumerics and -_/), a launching/terminating transition, an optional 30-7200 second heartbeat, CONTINUE/ABANDON default result, notification target and role set together, and metadata only with a notification target."
  }

  validation {
    condition = alltrue([
      for g in var.autoscaling_groups : alltrue([
        for hk, h in g.lifecycle_hooks : alltrue([
          for ok, o in g.lifecycle_hooks : hk == ok || lower(h.name) != lower(o.name)
        ])
      ])
    ])
    error_message = "Lifecycle hook names must be unique within an Auto Scaling group (case-insensitive)."
  }
}
