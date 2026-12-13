# aws/ecs-service

Map-keyed module for ECS services: each entry creates one task definition
(and its containers via JSON) and one service running it, with FARGATE
first, optional capacity provider strategies, awsvpc networking, ALB/NLB
target wiring, Service Connect, Cloud Map registries and deployment
circuit breaker.

The task definition is nested inside each service entry — a service's
task definition is 1:1 with it, which also enables plan-time checks
between them. FARGATE-first defaults (`network_mode = "awsvpc"`,
`requires_compatibilities = ["FARGATE"]`, `launch_type = "FARGATE"`) are
a deliberate deviation from provider defaults; EC2 consumers override all
three explicitly.

## Destroy semantics (read before using)

- Removing a key drains and deletes the service (tasks stop
  asynchronously; targets deregister from target groups), then removes
  the task definition resource from state — the provider deregisters the
  revision it held (INACTIVE, still in the account, not deleted).
  Deleting INACTIVE revisions is consumer-side (`DeleteTaskDefinitions`).
- Deleting the cluster requires all services gone (see `aws/ecs-cluster`).

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `services` | `map(object)` | `{}` | Map of services keyed by an arbitrary unique ID. |

### `services` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Service name, 1–255 characters of letters/digits/hyphens/underscores (validated). |
| `cluster` | `string` | — | Cluster ARN (from `aws/ecs-cluster` `cluster_arns`). |
| `task_definition` | `object` | — | Per-service task definition; see the table below. |
| `desired_count` | `number` | `1` | Desired task count. For `desired_count_mode = "external"` it is seeded at creation only. |
| `desired_count_mode` | `string` | `managed` | `managed` (Terraform owns `desired_count`) or `external` (an autoscaler owns it; the module ignores later changes). Switching an existing key replaces the service unless the state address is moved — see Notes. |
| `launch_type` | `string` | `FARGATE` | `FARGATE`, `EC2` or `EXTERNAL` (validated). Silently superseded when `capacity_provider_strategy` is set (the API rejects both). |
| `capacity_provider_strategy` | `list(object)` | `[]` | Strategy entries `{capacity_provider, weight, base}`. Changing it requires `force_new_deployment = true`. |
| `network_configuration` | `object` | — | `{subnets, security_group_ids, assign_public_ip}`. Required for awsvpc (validated); forbidden otherwise. |
| `load_balancers` | `map(object)` | `{}` | Map of `{target_group_arn, container_name, container_port}` — `container_name` must exist in the container definitions JSON (validated). Pair with `aws/alb` target groups (`target_type = "ip"` for awsvpc services). |
| `service_registries` | `object` | — | Cloud Map registry; use the `container_name`/`container_port` pair or `port` alone, never both (validated; see the table below). |
| `service_connect_configuration` | `object` | — | Service Connect configuration; see the table below. |
| `deployment_maximum_percent` | `number` | `200` | Max healthy tasks during a deployment. |
| `deployment_minimum_healthy_percent` | `number` | `100` | Min healthy tasks during a deployment. |
| `deployment_circuit_breaker` | `object` | — | `{enable, rollback}` — fail closed on bad deployments and optionally roll back. |
| `health_check_grace_period_seconds` | `number` | — | Grace period before counting tasks toward the minimum. |
| `platform_version` | `string` | — | Fargate platform version; defaults to `LATEST`, which is not pinned and updates on its own. |
| `enable_execute_command` | `bool` | `false` | Allow exec into tasks; pair with cluster execute-command configuration and task-role SSM permissions. |
| `force_new_deployment` | `bool` | `false` | Force a fresh deployment on change (needed for capacity-provider strategy updates). |
| `propagate_tags` | `string` | — | `SERVICE` or `TASK_DEFINITION` (validated). |
| `enable_ecs_managed_tags` | `bool` | — | ECS-managed tags on the service. |
| `tags` | `map(string)` | `{}` | Tags; merged with `Name = name` (consumer tags win on any other key). |
| `task_definition.family` | `string` | — | Family name, 1–255 characters of letters/digits/hyphens/underscores (validated). |
| `task_definition.container_definitions` | `string` | — | JSON container definitions — build with `jsonencode()` consumer-side (deterministic string, no formatting diffs). Validated: decodes to a list, every container has non-empty `name` and `image`. |
| `task_definition.cpu` | `number` | — | Task-level CPU units (1024 = 1 vCPU). Required for FARGATE (validated). |
| `task_definition.memory` | `number` | — | Task-level memory in MiB. Required for FARGATE (validated). |
| `task_definition.network_mode` | `string` | `awsvpc` | `awsvpc`, `bridge`, `host` or `none` (validated). |
| `task_definition.requires_compatibilities` | `list(string)` | `["FARGATE"]` | Among `EC2`, `FARGATE`, `EXTERNAL`, `MANAGED_INSTANCES` (validated). |
| `task_definition.execution_role_arn` | `string` | — | Task execution role (pull, logs, secrets). |
| `task_definition.task_role_arn` | `string` | — | Application role for the containers. |
| `task_definition.runtime_platform` | `object` | — | `{cpu_architecture, operating_system_family}`. |
| `task_definition.ephemeral_storage` | `object` | — | `{size_in_gib}` — 21–200 GiB (validated). |
| `task_definition.track_latest` | `bool` | — | Track the latest ACTIVE revision instead of the one in state (provider floor 5.37 — keep pins at the consumer root). |
| `task_definition.volumes` | `map(object)` | `{}` | Map of `{name, host_path, efs_volume_configuration}` volumes; EFS config nests `{file_system_id, root_directory, transit_encryption, transit_encryption_port, authorization_config}` with `{access_point_id, iam}`. |
| `task_definition.tags` | `map(string)` | `{}` | Task-definition tags; merged with `Name = family`. |

### `service_registries` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `registry_arn` | `string` | — | Cloud Map service ARN (from `aws/cloud-map` `service_arns`); required and non-blank (validated). |
| `container_name` | `string` | `null` | Container to register; set together with `container_port` (validated), and not with `port`. |
| `container_port` | `number` | `null` | Container port to register; 1–65535 (validated). |
| `port` | `number` | `null` | Port used when the Cloud Map service has an SRV record; 1–65535 (validated). awsvpc-only, and not with the container pair. |

### `service_connect_configuration` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `enabled` | `bool` | — | Enable Service Connect. Required. |
| `namespace` | `string` | `null` | HTTP namespace name or ARN (from `aws/cloud-map` `namespace_arns`); omit to use the cluster default namespace. |
| `log_configuration` | `object` | `null` | `{log_driver, options, secret_options}`; `secret_options` is a map of `{name, value_from}` (validated non-blank). |
| `services` | `map(object)` | `{}` | Service Connect services keyed by an arbitrary ID; see below. |

### `service_connect_configuration.services` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `port_name` | `string` | — | Named `portMappings` entry in the container definitions (validated). Required. |
| `discovery_name` | `string` | `null` | Name of the Cloud Map service ECS creates for this service. |
| `ingress_port_override` | `number` | `null` | Port the Service Connect proxy listens on, 1–65535 (validated). |
| `client_alias` | `object` | — | `{port, dns_name}`; required for every service entry and `port` must be 1–65535 (validated). |

## Outputs

`service_arns` — map of service key => service ARN.
`service_names` — map of service key => service name.
`task_definition_arns` — map of service key => task definition ARN
(including the `:revision` suffix).

## Example

```hcl
services = {
  "api" = {
    name    = "example-api"
    cluster = dependency.cluster.outputs.cluster_arns["main"]
    task_definition = {
      family                = "example-api"
      container_definitions = jsonencode([
        {
          name  = "api"
          image = "123456789012.dkr.ecr.us-east-1.amazonaws.com/example-api:latest"
          portMappings = [
            { name = "http", containerPort = 8080, protocol = "tcp" }
          ]
        }
      ])
      cpu    = 256
      memory = 512
    }
    network_configuration = {
      subnets            = dependency.network.outputs.subnet_ids["private"]
      security_group_ids = dependency.network.outputs.security_group_ids["tasks"]
    }
    service_connect_configuration = {
      enabled   = true
      namespace = dependency.cloud_map.outputs.namespace_arns["connect"]
      services = {
        "http" = {
          port_name    = "http"
          client_alias = { port = 8080 }
        }
      }
    }
    service_registries = {
      registry_arn   = dependency.cloud_map.outputs.service_arns["api-dns"]
      container_name = "api"
      container_port = 8080
    }
    deployment_circuit_breaker = {
      enable   = true
      rollback = true
    }
  }
}
```

## Notes

- Keys are arbitrary unique identifiers, not service names; multiple
  services can share a name on different clusters.
- A task-definition configuration change registers a **new revision** and
  replaces the old resource; a tags-only change is applied in place. The
  provider deregisters the replaced revision (INACTIVE — still in the
  account, not deleted). Services pinned to it keep running and can still
  scale; new `RunTask` requests against it fail. Deleting INACTIVE
  revisions is consumer-side (`DeleteTaskDefinitions`).
- **A non-empty `capacity_provider_strategy` supersedes `launch_type`
  silently** — the module nulls `launch_type` because the API rejects
  both; an explicit `launch_type = "EC2"` next to a strategy is ignored.
  Strategy changes additionally need `force_new_deployment = true` to
  roll out.
- The service `iam_role` (EC2-classic style role for bridge/host with
  load balancers) is deliberately not exposed: awsvpc is the module's
  default path and the API forbids specifying it there.
- Execute-command pairs with `aws/ecs-cluster`
  `execute_command_configuration` plus task-role SSM permissions.
- Autoscaling: set `desired_count_mode = "external"` when an
  `aws/application-autoscaling` target on `ecs:service:DesiredCount` owns
  the count. External services seed `desired_count` at creation, then
  ignore later drift and configuration changes to it; managed services
  keep Terraform ownership. Switching an existing key between modes moves
  it to a different resource address, so migrate the state instead of
  letting Terraform replace the service:
  `tofu state mv 'aws_ecs_service.service["api"]' 'aws_ecs_service.external["api"]'`
  — prefix both addresses with their real module path when the module is
  not at the root (`module.ecs.` in a consumer unit). Check the source
  address first: `tofu state mv` exits non-zero when it is absent, so skip
  the move when the key already lives on the target address. Edit the mode
  and move the state in the same change, before any apply, and confirm the
  plan is an in-place update or no change — reject a destroy/create in
  either direction. To hand
  the count back: stop the autoscaler, reconcile `desired_count` with live
  capacity, move the address in reverse, then switch to managed mode and
  apply — never leave two controllers scaling the same service.
- Service Connect needs a named `portMappings` entry for every
  `service_connect_configuration.services.port_name` (validated), exactly
  one `client_alias` with a port per service entry, and an HTTP namespace
  (`aws/cloud-map` `namespace_arns`); omit `namespace` to use the
  cluster's default Service Connect namespace.
- `service_registries` registers tasks in an existing Cloud Map DNS
  service (`aws/cloud-map` `service_arns`). Use the
  `container_name`/`container_port` pair, or `port` alone for awsvpc with
  SRV records — never both (validated); bridge/host services require the
  pair.
- Placement constraints/strategies and `scheduling_strategy = "DAEMON"`
  are out of scope; add consumer-side or on request.

## Import

```hcl
import {
  to = aws_ecs_service.service["api"]
  id = "example-main/example-api"
}

import {
  to = aws_ecs_service.external["worker"]
  id = "example-main/example-worker"
}

import {
  to = aws_ecs_task_definition.task_definition["api"]
  id = "arn:aws:ecs:eu-west-1:123456789012:task-definition/example-api:7"
}
```

`aws_ecs_service` ← `<cluster-name>/<service-name>`, at
`aws_ecs_service.service` or `aws_ecs_service.external` to match the
entry's `desired_count_mode` (prefix the address with its module path when
the module is not at the root).
`aws_ecs_task_definition` ← full task definition ARN
(`arn:...:task-definition/<family>:<revision>`).
