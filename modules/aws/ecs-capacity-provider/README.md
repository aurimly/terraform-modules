# aws/ecs-capacity-provider

Map-keyed module for ECS capacity providers backed by EC2 Auto Scaling
groups: managed scaling (step sizes, target capacity, instance warmup),
managed draining, and managed termination protection.

## Behaviour notes

- One entry creates one `aws_ecs_capacity_provider` bound to an existing
  Auto Scaling group ARN. The module does not create the group — pair it
  with `aws/autoscaling` and pass `autoscaling_group_arns`.
- Names are 1-255 characters of letters, digits, hyphens and underscores
  (validated); a name change replaces the provider. Capacity provider
  names are unique per account and region.
- `managed_draining` defaults to `ENABLED` at creation. Set it to
  `DISABLED` explicitly to allow instance termination to drain tasks
  without ECS-managed draining.
- `managed_termination_protection = "ENABLED"` requires the Auto Scaling
  group to have instance scale-in protection enabled
  (`protect_from_scale_in = true`); otherwise the API rejects the
  provider.
- Adding the capacity provider also adds an `AmazonECSManaged` tag to the
  Auto Scaling group. Keep that tag in the group's configuration — as
  `aws/autoscaling` `tags` — or plan will try to remove it on every run
  and new instances may miss it.
- `managed_instances_provider` (ECS Managed Instances) is out of scope in
  v1; ASG-backed providers only.

## Destroy semantics (read before using)

- ECS refuses to delete a capacity provider that is still associated with
  a cluster through `aws_ecs_cluster_capacity_providers`. The association
  lives in `aws/ecs-cluster`: remove the provider name from
  `capacity_providers` **and** from any `default_capacity_provider_strategy`
  entry there, apply, then remove the entry here. Removing only the
  association list fails the cluster module's validation because the
  default strategy still references it.
- Replacing a provider (for example a name change) has the same
  constraint: detach it from both lists, apply, let this module replace
  it, then re-associate. The upstream `replace_triggered_by` workaround
  belongs on the `aws_ecs_cluster_capacity_providers` resource inside
  `aws/ecs-cluster`, which does not expose it.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `capacity_providers` | `map(object)` | `{}` | Map of capacity providers keyed by an arbitrary unique ID. |

### `capacity_providers` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Capacity provider name (validated). Required. |
| `auto_scaling_group_provider` | `object` | — | ASG backing configuration; see below. Required. |
| `tags` | `map(string)` | `{}` | Tags applied to the capacity provider. |

### `auto_scaling_group_provider` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `auto_scaling_group_arn` | `string` | — | ARN of the backing Auto Scaling group. Required. |
| `managed_draining` | `string` | `null` | `ENABLED` or `DISABLED`; provider default at creation is `ENABLED`. |
| `managed_termination_protection` | `string` | `null` | `ENABLED` or `DISABLED`. `ENABLED` requires ASG scale-in protection. |
| `managed_scaling` | `object` | `null` | ECS-managed scaling settings; see below. |

### `managed_scaling` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `status` | `string` | `null` | `ENABLED` or `DISABLED`. |
| `minimum_scaling_step_size` | `number` | `null` | Minimum step size, 1-10000. |
| `maximum_scaling_step_size` | `number` | `null` | Maximum step size, 1-10000, not below the minimum. |
| `target_capacity` | `number` | `null` | Target utilization, 1-100. |
| `instance_warmup_period` | `number` | `null` | Seconds after launch before an instance contributes to scaling metrics, 0-10000 (provider default 300). |

## Outputs

| Name | Description |
|---|---|
| `capacity_provider_arns` | Map of provider key => ARN. |
| `capacity_provider_names` | Map of provider key => name (feed `aws/ecs-cluster` `capacity_providers`). |

## Example

```hcl
capacity_providers = {
  "ecs" = {
    name = "example-ecs"

    auto_scaling_group_provider = {
      auto_scaling_group_arn         = dependency.autoscaling.outputs.autoscaling_group_arns["ecs"]
      managed_termination_protection = "ENABLED"
      managed_draining               = "ENABLED"

      managed_scaling = {
        status                    = "ENABLED"
        minimum_scaling_step_size = 1
        maximum_scaling_step_size = 10
        target_capacity           = 80
      }
    }

    tags = {
      Environment = "example"
    }
  }
}
```

The provider name is what `aws/ecs-cluster` associates:

```hcl
clusters = {
  "main" = {
    name               = "example-main"
    capacity_providers = [dependency.capacity_provider.outputs.capacity_provider_names["ecs"]]
    default_capacity_provider_strategy = [
      { capacity_provider = dependency.capacity_provider.outputs.capacity_provider_names["ecs"], weight = 1 }
    ]
  }
}
```

## Notes

- Keys are arbitrary unique identifiers, not provider names; the name is
  what ECS and `aws/ecs-cluster` reference.
- Pair with `aws/autoscaling`: the group must carry the
  `AmazonECSManaged` tag and, when managed termination protection is on,
  `protect_from_scale_in = true`.
- Provider-managed scaling only works for ASG capacity providers with
  instance warmup periods and step sizes within the validated bounds;
  values outside them are rejected before apply.

## Import

`aws_ecs_capacity_provider` ← capacity provider ARN
(`arn:aws:ecs:<region>:<account>:capacity-provider/<name>`).
