# aws/ecs-task-definition

Map-keyed module for standalone ECS task definitions: families that are
built once and run on demand — EventBridge Scheduler targets, Step
Functions `ecs:runTask`, batch workloads or manually registered tasks.
`aws/ecs-service` keeps task definitions nested because a service's task
definition is 1:1 with it; this module is for everything else.

## Behaviour notes

- One entry creates one `aws_ecs_task_definition`. A configuration
  change replaces the resource with a new revision; a tags-only change is
  applied in place. On replacement or removal the provider calls
  `DeregisterTaskDefinition`, which marks the old revision **INACTIVE** —
  the revision record stays in the account, and tasks already running
  keep running, but new tasks cannot start from it. `skip_destroy` is not
  exposed; consumers pinning an older revision ARN must move the pin
  before the next configuration change.
- FARGATE-first defaults match `aws/ecs-service`: `network_mode =
  "awsvpc"`, `requires_compatibilities = ["FARGATE"]`, and FARGATE task
  definitions are validated to set `cpu`, `memory` and `awsvpc`.
- `container_definitions` is the raw JSON document (build it with
  `jsonencode()` consumer-side). The module validates that it decodes to
  a non-empty list where every container has a name and an image.
- Volumes support `host_path`, Docker, EFS, FSx for Windows File Server
  and S3 Files backends; at most one backend per volume, at most one
  `configure_at_launch` volume per task definition, and no static backend
  on a launch volume (all validated).
- `s3files_volume_configuration` needs AWS provider 6.41.0 or newer on
  the consumer side. `fsx_windows_file_server_volume_configuration` is
  for Windows containers only; `docker_volume_configuration` is for EC2
  launch types, and its `scope = "shared"` is the only scope where
  `autoprovision` takes effect. An EFS `authorization_config` requires
  `transit_encryption = "ENABLED"`, and with an access point
  `root_directory` must be omitted or `/`.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `task_definitions` | `map(object)` | `{}` | Map of task definitions keyed by an arbitrary unique ID. |

### `task_definitions` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `family` | `string` | — | Family name, 1-255 characters of letters/digits/hyphens/underscores (validated). Required. |
| `container_definitions` | `string` | — | JSON container definitions (validated). Required. |
| `cpu` | `number` | `null` | Task-level CPU units (1024 = 1 vCPU). Required for FARGATE (validated). |
| `memory` | `number` | `null` | Task-level memory in MiB. Required for FARGATE (validated). |
| `network_mode` | `string` | `awsvpc` | `awsvpc`, `bridge`, `host` or `none` (validated). |
| `requires_compatibilities` | `list(string)` | `["FARGATE"]` | Among `EC2`, `FARGATE`, `EXTERNAL`, `MANAGED_INSTANCES` (validated). |
| `execution_role_arn` | `string` | `null` | Task execution role (image pull, logs, secrets). |
| `task_role_arn` | `string` | `null` | Application role for the containers. |
| `runtime_platform` | `object` | `null` | `{cpu_architecture, operating_system_family}`; CPU architecture is `X86_64` or `ARM64` (validated). |
| `ephemeral_storage` | `object` | `null` | `{size_in_gib}`, 21-200 GiB (validated). |
| `track_latest` | `bool` | `null` | Track the latest ACTIVE revision instead of the one in state. |
| `volumes` | `map(object)` | `{}` | Volumes keyed by an arbitrary unique ID; see below. |
| `tags` | `map(string)` | `{}` | Tags; merged with `Name = family`. |

### `volumes` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Volume name, 1-255 characters of letters/digits/hyphens/underscores (validated). Required. |
| `host_path` | `string` | `null` | Host path for EC2 tasks; omit for an empty nonpersistent volume. |
| `configure_at_launch` | `bool` | `null` | Configure the volume at launch (EBS). At most one volume per task definition and no static backend on it (validated). |
| `docker_volume_configuration` | `object` | `null` | `{autoprovision, driver, driver_opts, labels, scope}`; scope is `task` or `shared` (validated). |
| `efs_volume_configuration` | `object` | `null` | `{file_system_id, root_directory, transit_encryption, transit_encryption_port, authorization_config}`; see below. |
| `fsx_windows_file_server_volume_configuration` | `object` | `null` | `{file_system_id, root_directory, authorization_config = {credentials_parameter, domain}}`. |
| `s3files_volume_configuration` | `object` | `null` | `{file_system_arn, access_point_arn, root_directory, transit_encryption_port}`; provider 6.41.0+. |

### `efs_volume_configuration` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `file_system_id` | `string` | — | EFS file system ID. Required. |
| `root_directory` | `string` | `null` | Directory mounted as the root; with an access point it must be omitted or `/` (validated). |
| `transit_encryption` | `string` | `null` | `ENABLED` or `DISABLED` (validated); required to be `ENABLED` with an authorization config. |
| `transit_encryption_port` | `number` | `null` | Transit encryption port. |
| `authorization_config` | `object` | `null` | `{access_point_id, iam}`; `iam` is `ENABLED` or `DISABLED`. |

## Outputs

| Name | Description |
|---|---|
| `task_definition_arns` | Map of key => full revision ARN (includes `:revision`). |
| `task_definition_arns_without_revision` | Map of key => ARN without the revision suffix (feed `ecs:runTask`). |
| `task_definition_revisions` | Map of key => revision number. |
| `task_definition_families` | Map of key => family name. |

## Example

```hcl
task_definitions = {
  "reports" = {
    family                = "example-reports"
    container_definitions = jsonencode([
      {
        name      = "reports"
        image     = "example.ecr/reports:1.0.0"
        essential = true
        portMappings = [
          { name = "http", containerPort = 8080, protocol = "tcp" }
        ]
      }
    ])
    cpu    = 512
    memory = 1024

    execution_role_arn = dependency.iam.outputs.role_arns["ecs-execution"]
    task_role_arn      = dependency.iam.outputs.role_arns["reports"]

    volumes = {
      "shared" = {
        name = "shared"

        efs_volume_configuration = {
          file_system_id     = dependency.efs.outputs.file_system_ids["shared"]
          transit_encryption = "ENABLED"
          authorization_config = {
            access_point_id = dependency.efs.outputs.access_point_ids["reports"]
            iam             = "ENABLED"
          }
        }
      }
    }

    tags = { Environment = "example" }
  }
}
```

The revisionless ARN is what an EventBridge Scheduler `ecs:runTask`
target usually takes; use the full revision ARN to pin a specific
revision:

```hcl
target = {
  arn      = "arn:aws:ecs:eu-west-1:123456789012:cluster/example-main"
  role_arn = dependency.iam.outputs.role_arns["scheduler"]
  ecs_parameters = {
    task_definition_arn = dependency.task_definition.outputs.task_definition_arns_without_revision["reports"]
    launch_type         = "FARGATE"
    network_configuration = {
      subnets          = dependency.network.outputs.subnet_ids["private"]
      security_groups  = [dependency.security_group.outputs.security_group_ids["reports"]]
      assign_public_ip = false
    }
  }
}
```

## Notes

- Keys are arbitrary unique identifiers, not family names.
- Revisions accumulate: a configuration change registers a new revision
  and deregisters (INACTIVE) the one it replaced; nothing here deletes
  revisions, and `DeleteTaskDefinitions` is consumer-side. A deregistered
  revision still backs running services (they can scale), but new
  `RunTask` requests and deployments against it fail — update pinned
  references in the same change that replaces the revision.
- `container_definitions` must include `logConfiguration` and any
  `secrets`/`environment` values the task needs; the module wraps the JSON
  verbatim (see the provider note on escaping quotes in JSON strings).
- EFS volumes require the task's security groups to reach the file system
  mount targets; that wiring is consumer-side.

## Import

```hcl
import {
  to = aws_ecs_task_definition.task_definition["reports"]
  id = "arn:aws:ecs:eu-west-1:123456789012:task-definition/example-reports:3"
}
```

`aws_ecs_task_definition` ← full revision ARN
(`arn:aws:ecs:<region>:<account>:task-definition/<family>:<revision>`).
