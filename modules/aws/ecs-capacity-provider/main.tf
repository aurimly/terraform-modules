resource "aws_ecs_capacity_provider" "capacity_provider" {
  for_each = var.capacity_providers

  name = each.value.name

  auto_scaling_group_provider {
    auto_scaling_group_arn         = each.value.auto_scaling_group_provider.auto_scaling_group_arn
    managed_draining               = each.value.auto_scaling_group_provider.managed_draining
    managed_termination_protection = each.value.auto_scaling_group_provider.managed_termination_protection

    dynamic "managed_scaling" {
      for_each = each.value.auto_scaling_group_provider.managed_scaling != null ? [each.value.auto_scaling_group_provider.managed_scaling] : []

      content {
        instance_warmup_period    = managed_scaling.value.instance_warmup_period
        maximum_scaling_step_size = managed_scaling.value.maximum_scaling_step_size
        minimum_scaling_step_size = managed_scaling.value.minimum_scaling_step_size
        status                    = managed_scaling.value.status
        target_capacity           = managed_scaling.value.target_capacity
      }
    }
  }

  tags = each.value.tags
}
