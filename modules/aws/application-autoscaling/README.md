# aws/application-autoscaling

Map-keyed module for Application Auto Scaling: scalable targets for ECS
services, DynamoDB tables and indexes, Aurora read replicas, Lambda
provisioned concurrency and other namespaces, with step-scaling and
target-tracking policies and scheduled actions.

## Behaviour notes

- One entry creates one `aws_appautoscaling_target`. `policies` and
  `scheduled_actions` are separate resources nested under each target;
  their outputs use `target-key.policy-key` and `target-key.action-key`.
  Target and child map keys must not contain `.`, because the flattened
  keys use it as the separator.
- `service_namespace`, `scalable_dimension` and `resource_id` must name
  the same target. Common combinations:
  - ECS service: `ecs` / `ecs:service:DesiredCount` /
    `service/<cluster-name>/<service-name>`.
  - DynamoDB table: `dynamodb` / `dynamodb:table:ReadCapacityUnits` /
    `table/<table-name>` (indexes use `dynamodb:index:*` and
    `table/<table-name>/index/<index-name>`).
  - Aurora replica: `rds` / `rds:cluster:ReadReplicaCount` /
    `cluster:<cluster-id>`.
  - Lambda provisioned concurrency: `lambda` /
    `lambda:function:ProvisionedConcurrency` /
    `function:<function-name>:<alias-or-version>`.
- `policy_type` is inferred from the configured block: target tracking
  when `target_tracking_scaling_policy_configuration` is set, step scaling
  otherwise. The provider's own default is `StepScaling`, which rejects a
  target-tracking-only policy; set `policy_type` explicitly to pin it.
- Step-scaling bounds are strings in the provider schema. The module
  checks they are numeric and that the lower bound is below the upper
  bound; `scaling_adjustment` must be a non-zero integer. DynamoDB
  targets support target tracking and scheduled scaling only — AWS
  rejects step scaling for them.
- Target tracking accepts exactly one of a predefined or a customized
  metric. `ALBRequestCountPerTarget` needs `resource_label`. Customized
  metrics support a single CloudWatch metric with dimensions; metric math
  (`metrics`) is out of scope in v1.
- `PredictiveScaling` is out of scope in v1 (Application Auto Scaling
  supports predictive scaling for ECS services only).
- `role_arn` is optional; most namespaces use an IAM service-linked role
  and ignore a custom role. Create the service-linked role yourself only
  when the account cannot auto-create it.
- `suspended_state` pauses dynamic scale-in, dynamic scale-out or
  scheduled scaling in place, without deleting the target or policies.
- Targets created before 2023-03-20 may have no ARN and cannot carry
  tags. The provider recommends `lifecycle.ignore_changes = [tags_all]`
  for such imported targets; consume the target untagged in that case.
- Scheduled actions accept `at(...)`, `rate(...)` and `cron(...)`
  expressions. `timezone` applies to `at` and `cron` only —
  `start_time`/`end_time` are RFC 3339 and unaffected.
- Pair with `aws/ecs-service`: set `desired_count_mode = "external"` on
  the service so the module seeds `desired_count` at creation and then
  stops tracking it. With the default `managed` mode the module plans the
  configured count back on every run and fights the scaler. Switching an
  existing service moves it to a different resource address — migrate the
  state first (see the `aws/ecs-service` README).

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `scalable_targets` | `map(object)` | `{}` | Map of scalable targets keyed by an arbitrary unique ID. |

### `scalable_targets` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `min_capacity` | `number` | — | Minimum capacity, non-negative. Required. |
| `max_capacity` | `number` | — | Maximum capacity, at least 1 and not below the minimum. Required. |
| `service_namespace` | `string` | — | AWS service namespace (for example `ecs`, `dynamodb`, `rds`, `lambda`). Required. |
| `scalable_dimension` | `string` | — | Scalable dimension (for example `ecs:service:DesiredCount`). Required. |
| `resource_id` | `string` | — | Resource identifier in the namespace's format. Required. |
| `role_arn` | `string` | `null` | IAM role for scaling actions; defaults to a service-linked role. |
| `suspended_state` | `object` | `null` | Scaling suspension flags; see below. |
| `tags` | `map(string)` | `{}` | Tags applied to the scalable target. |
| `policies` | `map(object)` | `{}` | Scaling policies keyed by an arbitrary ID; see below. |
| `scheduled_actions` | `map(object)` | `{}` | Scheduled actions keyed by an arbitrary ID; see below. |

### `suspended_state` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `dynamic_scaling_in_suspended` | `bool` | `null` | Suspend scale-in. |
| `dynamic_scaling_out_suspended` | `bool` | `null` | Suspend scale-out. |
| `scheduled_scaling_suspended` | `bool` | `null` | Suspend scheduled scaling. |

### `policies` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Policy name, 1-255 characters, unique within the target. Required. |
| `policy_type` | `string` | inferred | `StepScaling` or `TargetTrackingScaling`; inferred from the configured block. |
| `step_scaling_policy_configuration` | `object` | `null` | Required for step scaling; see below. |
| `target_tracking_scaling_policy_configuration` | `object` | `null` | Required for target tracking; see below. |

Exactly one configuration block is required per policy.

### `step_scaling_policy_configuration` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `adjustment_type` | `string` | `null` | `ChangeInCapacity`, `ExactCapacity` or `PercentChangeInCapacity`. |
| `cooldown` | `number` | `null` | Seconds between scaling activities. |
| `metric_aggregation_type` | `string` | `null` | `Minimum`, `Maximum` or `Average`. |
| `min_adjustment_magnitude` | `number` | `null` | Minimum integer adjustment for percent changes, at least 1. |
| `step_adjustments` | `list(object)` | `[]` | Each entry has `metric_interval_lower_bound`, `metric_interval_upper_bound` (numeric strings) and `scaling_adjustment` (non-zero integer). |

### `target_tracking_scaling_policy_configuration` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `target_value` | `number` | — | Target metric value, positive. Required. |
| `disable_scale_in` | `bool` | `null` | Disable scale-in for the policy. |
| `scale_in_cooldown` | `number` | `null` | Seconds before another scale-in activity. |
| `scale_out_cooldown` | `number` | `null` | Seconds before another scale-out activity. |
| `predefined_metric_specification` | `object` | `null` | `predefined_metric_type` and optional `resource_label`. |
| `customized_metric_specification` | `object` | `null` | `metric_name`, `namespace`, `statistic` (`Average`, `Minimum`, `Maximum`, `SampleCount`, `Sum`), optional `unit`, and a `dimensions` list of `{name, value}`. |

Set exactly one of `predefined_metric_specification` or
`customized_metric_specification`. The predefined metric type is
namespace-specific (for example `ECSServiceAverageCPUUtilization`,
`DynamoDBReadCapacityUtilization`, `RDSReaderAverageCPUUtilization`);
`ALBRequestCountPerTarget` requires `resource_label`.

### `scheduled_actions` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Action name, unique within the target. Required. |
| `schedule` | `string` | — | `at(...)`, `rate(...)` or `cron(...)` expression. Required. |
| `timezone` | `string` | `null` | IANA time zone for `at`/`cron` expressions; default `UTC`. |
| `start_time` | `string` | `null` | RFC 3339 start time. |
| `end_time` | `string` | `null` | RFC 3339 end time. |
| `scalable_target_action` | `object` | — | `min_capacity` and/or `max_capacity` (integer strings); at least one is required. |

## Outputs

| Name | Description |
|---|---|
| `scalable_target_arns` | Map of target key => target ARN. |
| `scalable_target_ids` | Map of target key => provider ID (the namespace's `resource_id`). |
| `policy_arns` | Map of `target-key.policy-key` => policy ARN. |
| `policy_alarm_arns` | Map of `target-key.policy-key` => CloudWatch alarm ARNs created by the policy. |
| `scheduled_action_arns` | Map of `target-key.action-key` => scheduled action ARN. |

## Example

```hcl
scalable_targets = {
  "api" = {
    min_capacity       = 1
    max_capacity       = 10
    service_namespace  = "ecs"
    scalable_dimension = "ecs:service:DesiredCount"
    resource_id        = "service/example-cluster/example-api"

    policies = {
      "cpu" = {
        name = "example-cpu"

        target_tracking_scaling_policy_configuration = {
          target_value       = 60
          scale_in_cooldown  = 300
          scale_out_cooldown = 60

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
```

## Import

- `aws_appautoscaling_target` ←
  `<service-namespace>/<resource-id>/<scalable-dimension>`.
- `aws_appautoscaling_policy` ←
  `<service-namespace>/<resource-id>/<scalable-dimension>/<policy-name>`.

Scheduled actions are managed as children of a target; keep the target
and its actions in the same state.
