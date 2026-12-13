variable "capacity_providers" {
  description = "Map of ECS capacity providers keyed by an arbitrary identifier. Each entry creates one Auto Scaling group-backed aws_ecs_capacity_provider."
  type = map(object({
    name = string

    auto_scaling_group_provider = object({
      auto_scaling_group_arn         = string
      managed_draining               = optional(string)
      managed_termination_protection = optional(string)

      managed_scaling = optional(object({
        instance_warmup_period    = optional(number)
        maximum_scaling_step_size = optional(number)
        minimum_scaling_step_size = optional(number)
        status                    = optional(string)
        target_capacity           = optional(number)
      }))
    })

    tags = optional(map(string), {})
  }))
  default = {}

  validation {
    condition     = alltrue([for p in var.capacity_providers : length(trimspace(p.name)) > 0 && length(p.name) <= 255 && can(regex("^[a-zA-Z0-9_-]+$", p.name))])
    error_message = "name must be 1-255 characters of letters, digits, hyphens and underscores (ECS capacity provider naming rules)."
  }

  validation {
    condition = alltrue([
      for p in var.capacity_providers :
      length(trimspace(p.auto_scaling_group_provider.auto_scaling_group_arn)) > 0 &&
      (p.auto_scaling_group_provider.managed_draining == null || contains(["ENABLED", "DISABLED"], p.auto_scaling_group_provider.managed_draining)) &&
      (p.auto_scaling_group_provider.managed_termination_protection == null || contains(["ENABLED", "DISABLED"], p.auto_scaling_group_provider.managed_termination_protection))
    ])
    error_message = "auto_scaling_group_provider needs a non-empty auto_scaling_group_arn; managed_draining and managed_termination_protection accept ENABLED or DISABLED."
  }

  validation {
    condition = alltrue([
      for p in var.capacity_providers : p.auto_scaling_group_provider.managed_scaling == null || (
        (p.auto_scaling_group_provider.managed_scaling.status == null || contains(["ENABLED", "DISABLED"], p.auto_scaling_group_provider.managed_scaling.status)) &&
        (p.auto_scaling_group_provider.managed_scaling.minimum_scaling_step_size == null || (p.auto_scaling_group_provider.managed_scaling.minimum_scaling_step_size >= 1 && p.auto_scaling_group_provider.managed_scaling.minimum_scaling_step_size <= 10000)) &&
        (p.auto_scaling_group_provider.managed_scaling.maximum_scaling_step_size == null || (p.auto_scaling_group_provider.managed_scaling.maximum_scaling_step_size >= 1 && p.auto_scaling_group_provider.managed_scaling.maximum_scaling_step_size <= 10000)) &&
        (p.auto_scaling_group_provider.managed_scaling.minimum_scaling_step_size == null || p.auto_scaling_group_provider.managed_scaling.maximum_scaling_step_size == null || p.auto_scaling_group_provider.managed_scaling.minimum_scaling_step_size <= p.auto_scaling_group_provider.managed_scaling.maximum_scaling_step_size) &&
        (p.auto_scaling_group_provider.managed_scaling.target_capacity == null || (p.auto_scaling_group_provider.managed_scaling.target_capacity >= 1 && p.auto_scaling_group_provider.managed_scaling.target_capacity <= 100)) &&
        (p.auto_scaling_group_provider.managed_scaling.instance_warmup_period == null || (p.auto_scaling_group_provider.managed_scaling.instance_warmup_period >= 0 && p.auto_scaling_group_provider.managed_scaling.instance_warmup_period <= 10000))
      )
    ])
    error_message = "managed_scaling status must be ENABLED or DISABLED; step sizes are 1-10000 with the minimum not above the maximum; target_capacity is 1-100; instance_warmup_period is 0-10000."
  }
}
