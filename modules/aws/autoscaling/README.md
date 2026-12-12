# aws/autoscaling

Map-keyed module for EC2 Auto Scaling: launch templates or mixed instances
policies, instance refresh, warm pools, lifecycle hooks, target-tracking,
step and simple scaling policies, and scheduled actions — one entry deploys a
complete group.

> **Provider floor** — requires the `aws` provider >= 6.57.1
> (`instance_lifecycle_policy` arrived in 6.56.0 and the
> `reservations-then-balanced` distribution strategy in 6.57.1). Verified
> against 6.75.0. Pin the provider at your root.

## Behaviour notes

- Set exactly one of `name` or `name_prefix`, exactly one of
  `launch_template` or `mixed_instances_policy`, and exactly one of
  `vpc_zone_identifier` or `availability_zones`.
- `policies`, `schedules` and `lifecycle_hooks` are separate resources nested
  under each group. Their outputs use `group-key.policy-key`,
  `group-key.schedule-key` and `group-key.hook-key` respectively. Group and
  child map keys must not contain `.`, because the flattened keys use it as
  the separator.
- Scaling policies support `SimpleScaling`, `StepScaling` and
  `TargetTrackingScaling`. Predictive scaling, launch configurations and
  classic ELB attachments are not supported.
- Target-tracking customized metrics support single-metric specifications
  with dimensions; CloudWatch metric math (`metrics`) is not exposed.
- `tags` are applied with `propagate_at_launch` (default `true`) and merged
  with `Name = name` when `name` is set. With `name_prefix` the final name is
  generated at apply time, so no `Name` tag is added. Tag propagation is one
  per-group setting; per-tag propagation is not exposed.
- `instance_refresh.triggers` accepts additional properties that start a
  refresh; launch template and mixed-instance changes always trigger one.
- `instance_maintenance_policy` percentages accept `-1` together to remove the
  policy on update, matching the provider; otherwise the minimum is 0-100 and
  the maximum 100-200.
- Not exposed in v1: `desired_capacity_type`, `context`, `timeouts`,
  `initial_lifecycle_hook` (use `lifecycle_hooks`), and `traffic_source`.
- Removing a group key deletes the group and its policies, schedules and
  hooks; scale-in protection and warm pools follow the group.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `autoscaling_groups` | `map(object)` | `{}` | Map of Auto Scaling groups keyed by an arbitrary unique identifier. |

### `autoscaling_groups` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Group name; set this or `name_prefix` (validated). |
| `name_prefix` | `string` | — | Prefix for a generated unique name; set this or `name`. |
| `min_size` | `number` | — | Minimum capacity; non-negative. Required. |
| `max_size` | `number` | — | Maximum capacity; at least `min_size`. Required. |
| `desired_capacity` | `number` | `null` | Desired capacity within `[min_size, max_size]`. |
| `vpc_zone_identifier` | `list(string)` | `[]` | Subnet IDs; conflicts with `availability_zones`. |
| `availability_zones` | `list(string)` | `[]` | Availability Zones; conflicts with `vpc_zone_identifier`. |
| `launch_template` | `object` | `null` | Launch template to use; see below. Conflicts with `mixed_instances_policy`. |
| `mixed_instances_policy` | `object` | `null` | Mixed instances policy; see below. Conflicts with `launch_template`. |
| `health_check_type` | `string` | `null` | `EC2` or `ELB`. |
| `health_check_grace_period` | `number` | `null` | Grace period in seconds. |
| `default_cooldown` | `number` | `null` | Cooldown between scaling activities in seconds. |
| `default_instance_warmup` | `number` | `null` | Warmup until instances contribute metrics, in seconds. |
| `termination_policies` | `list(string)` | `[]` | Termination policy names or Lambda ARNs. |
| `suspended_processes` | `list(string)` | `[]` | Processes to suspend. |
| `enabled_metrics` | `list(string)` | `[]` | Group metrics to collect. |
| `metrics_granularity` | `string` | `"1Minute"` | The only valid value. |
| `force_delete` | `bool` | `null` | Delete without draining instances. |
| `force_delete_warm_pool` | `bool` | `null` | Delete without draining the warm pool. |
| `max_instance_lifetime` | `number` | `null` | Maximum instance age in seconds. |
| `capacity_rebalance` | `bool` | `null` | Replace Spot instances on interruption notices. |
| `protect_from_scale_in` | `bool` | `null` | Enable scale-in protection. |
| `service_linked_role_arn` | `string` | `null` | Custom service-linked role ARN. |
| `placement_group` | `string` | `null` | Placement group name. |
| `wait_for_capacity_timeout` | `string` | `null` | Capacity wait duration (for example `10m`). |
| `min_elb_capacity` | `number` | `null` | Minimum healthy ELB capacity. |
| `wait_for_elb_capacity` | `number` | `null` | ELB capacity to wait for. |
| `ignore_failed_scaling_activities` | `bool` | `null` | Ignore failed activities while waiting. |
| `target_group_arns` | `list(string)` | `[]` | ALB/NLB target group ARNs. |
| `tags` | `map(string)` | `{}` | Tags; merged with `Name = name` when `name` is set. |
| `propagate_tags_at_launch` | `bool` | `true` | Propagate tags to launched instances. |
| `availability_zone_distribution` | `object` | `null` | `capacity_distribution_strategy` (`balanced-only`, `balanced-best-effort`, `reservations-then-balanced`). |
| `capacity_reservation_specification` | `object` | `null` | Capacity Reservation preference and target; see below. |
| `instance_maintenance_policy` | `object` | `null` | `min_healthy_percentage` and `max_healthy_percentage`. |
| `instance_lifecycle_policy` | `object` | `null` | `retention_triggers.terminate_hook_abandon` (`retain` or `terminate`). |
| `instance_refresh` | `object` | `null` | Rolling refresh configuration; see below. |
| `warm_pool` | `object` | `null` | Warm pool configuration; see below. |
| `policies` | `map(object)` | `{}` | Scaling policies keyed by an arbitrary ID; see below. |
| `schedules` | `map(object)` | `{}` | Scheduled actions keyed by an arbitrary ID; see below. |
| `lifecycle_hooks` | `map(object)` | `{}` | Lifecycle hooks keyed by an arbitrary ID; see below. |

### `launch_template` object

Set exactly one of `id` or `name`; `version` defaults to `$Default`.

| Attribute | Type | Default | Description |
|---|---|---|---|
| `id` | `string` | `null` | Launch template ID. |
| `name` | `string` | `null` | Launch template name. |
| `version` | `string` | `"$Default"` | Template version (`$Latest`, `$Default` or a number). |

### `mixed_instances_policy` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `launch_template` | `object` | — | Required; contains `launch_template_specification` and `override`. |
| `instances_distribution` | `object` | `null` | On-Demand/Spot distribution settings. |

`launch_template.launch_template_specification` sets exactly one of
`launch_template_id` or `launch_template_name` and a `version` (default
`$Default`).

`launch_template.override` entries:

| Attribute | Type | Default | Description |
|---|---|---|---|
| `instance_type` | `string` | — | Instance type for the override. Required. |
| `weighted_capacity` | `string` | `null` | Capacity weight for the instance type. |
| `launch_template_specification` | `object` | `null` | Per-override template (`launch_template_id` or `launch_template_name`, `version`). |

`instances_distribution` attributes:

| Attribute | Type | Default | Description |
|---|---|---|---|
| `on_demand_allocation_strategy` | `string` | `null` | `prioritized` or `lowest-price`. |
| `on_demand_base_capacity` | `number` | `null` | On-Demand instances before Spot. |
| `on_demand_percentage_above_base_capacity` | `number` | `null` | 0-100. |
| `spot_allocation_strategy` | `string` | `null` | `lowest-price`, `capacity-optimized`, `capacity-optimized-prioritized` or `price-capacity-optimized`. |
| `spot_instance_pools` | `number` | `null` | Spot pools per AZ (0-20). |
| `spot_max_price` | `string` | `null` | Maximum Spot price. |

### `capacity_reservation_specification` object

`capacity_reservation_target` sets exactly one of `capacity_reservation_ids`
or `capacity_reservation_resource_group_arns`.

| Attribute | Type | Default | Description |
|---|---|---|---|
| `capacity_reservation_preference` | `string` | `null` | `default`, `capacity-reservations-only`, `capacity-reservations-first` or `none`. |
| `capacity_reservation_target` | `object` | `null` | Reservation IDs or resource group ARNs. |

### `instance_refresh` object

`strategy` must be `Rolling`.

| Attribute | Type | Default | Description |
|---|---|---|---|
| `strategy` | `string` | — | `Rolling`. Required. |
| `triggers` | `list(string)` | `[]` | Extra properties that start a refresh. |
| `preferences` | `object` | `null` | Refresh preferences; see below. |

`preferences` attributes:

| Attribute | Type | Default | Description |
|---|---|---|---|
| `auto_rollback` | `bool` | `null` | Roll back on failed refresh. |
| `checkpoint_delay` | `number` | `null` | Delay between checkpoints in seconds. |
| `checkpoint_percentages` | `list(number)` | `[]` | Checkpoint percentages (1-100). |
| `instance_warmup` | `number` | `null` | Warmup before checking health, in seconds. |
| `max_healthy_percentage` | `number` | `null` | 100-200. |
| `min_healthy_percentage` | `number` | `null` | 0-100. |
| `scale_in_protected_instances` | `string` | `null` | `Ignore`, `Refresh` or `Wait`. |
| `skip_matching` | `bool` | `null` | Skip instances matching the template. |
| `standby_instances` | `string` | `null` | `Ignore`, `Terminate` or `Wait`. |
| `alarm_specification` | `object` | `null` | `alarms` list checked during refresh. |

### `warm_pool` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `pool_state` | `string` | `null` | `Stopped`, `Running` or `Hibernated`. |
| `min_size` | `number` | `null` | Minimum warm instances. |
| `max_group_prepared_capacity` | `number` | `null` | Maximum warm/pending capacity (`-1` for unlimited). |
| `instance_reuse_policy` | `object` | `null` | `reuse_on_scale_in`. |

### `policies` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Policy name, unique within the group. Required. |
| `policy_type` | `string` | `"SimpleScaling"` | `SimpleScaling`, `StepScaling` or `TargetTrackingScaling`. |
| `adjustment_type` | `string` | `null` | `ChangeInCapacity`, `ExactCapacity` or `PercentChangeInCapacity`. |
| `scaling_adjustment` | `number` | `null` | Simple scaling adjustment. |
| `cooldown` | `number` | `null` | Cooldown in seconds. |
| `estimated_instance_warmup` | `number` | `null` | Warmup in seconds. |
| `metric_aggregation_type` | `string` | `null` | `Minimum`, `Maximum` or `Average` (step scaling). |
| `min_adjustment_magnitude` | `number` | `null` | Minimum adjustment for percent changes. |
| `enabled` | `bool` | `null` | Enable the policy. |
| `target_tracking_configuration` | `object` | `null` | Required for `TargetTrackingScaling`; see below. |
| `step_adjustments` | `list(object)` | `[]` | Required for `StepScaling`; each has `metric_interval_lower_bound`, `metric_interval_upper_bound` (strings) and `scaling_adjustment` (number). |

`target_tracking_configuration` attributes:

| Attribute | Type | Default | Description |
|---|---|---|---|
| `target_value` | `number` | — | Target metric value. Required. |
| `disable_scale_in` | `bool` | `null` | Disable scale-in. |
| `predefined_metric_specification` | `object` | `null` | `predefined_metric_type` and optional `resource_label`. |
| `customized_metric_specification` | `object` | `null` | `metric_name`, `namespace`, `statistic`, optional `period`/`unit`, and `metric_dimension` list of `{name, value}`. |

Set exactly one of `predefined_metric_specification` or
`customized_metric_specification`. Predefined types are
`ASGAverageCPUUtilization`, `ASGAverageNetworkIn`, `ASGAverageNetworkOut`
and `ALBRequestCountPerTarget`; the last requires `resource_label`.

### `schedules` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `scheduled_action_name` | `string` | — | Action name, unique within the group. Required. |
| `min_size` | `number` | `null` | Minimum capacity. |
| `max_size` | `number` | `null` | Maximum capacity. |
| `desired_capacity` | `number` | `null` | Desired capacity. |
| `start_time` | `string` | `null` | RFC3339 start time. |
| `end_time` | `string` | `null` | RFC3339 end time. |
| `recurrence` | `string` | `null` | Cron expression. |
| `time_zone` | `string` | `null` | IANA time zone for the recurrence. |

At least one of `min_size`, `max_size` or `desired_capacity` is required.

### `lifecycle_hooks` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Hook name, unique within the group. Required. |
| `lifecycle_transition` | `string` | — | `autoscaling:EC2_INSTANCE_LAUNCHING` or `autoscaling:EC2_INSTANCE_TERMINATING`. Required. |
| `heartbeat_timeout` | `number` | `null` | 30-7200 seconds. |
| `default_result` | `string` | `null` | `CONTINUE` or `ABANDON`. |
| `notification_target_arn` | `string` | `null` | SNS or SQS target; set with `role_arn`. |
| `role_arn` | `string` | `null` | IAM role for notifications; set with `notification_target_arn`. |
| `notification_metadata` | `string` | `null` | Extra notification data; requires target and role. |

## Outputs

| Name | Description |
|---|---|
| `autoscaling_group_arns` | Map of group key => group ARN. |
| `autoscaling_group_names` | Map of group key => name (generated name with `name_prefix`). |
| `autoscaling_policy_arns` | Map of `group-key.policy-key` => policy ARN. |
| `autoscaling_schedule_arns` | Map of `group-key.schedule-key` => scheduled action ARN. |
| `autoscaling_lifecycle_hook_names` | Map of `group-key.hook-key` => hook name. |

## Example

```hcl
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

    target_group_arns = ["arn:aws:elasticloadbalancing:eu-west-1:123456789012:targetgroup/example/0123456789abcdef"]
    health_check_type = "ELB"

    tags = { Environment = "example" }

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
```
