variable "task_definitions" {
  description = "Map of ECS task definitions keyed by an arbitrary identifier. Each entry creates one aws_ecs_task_definition to run with EventBridge Scheduler, ECS RunTask or another orchestrator."
  type = map(object({
    family                   = string
    container_definitions    = string
    cpu                      = optional(number)
    memory                   = optional(number)
    network_mode             = optional(string, "awsvpc")
    requires_compatibilities = optional(list(string), ["FARGATE"])
    execution_role_arn       = optional(string)
    task_role_arn            = optional(string)
    runtime_platform = optional(object({
      cpu_architecture        = optional(string)
      operating_system_family = optional(string)
    }))
    ephemeral_storage = optional(object({
      size_in_gib = number
    }))
    track_latest = optional(bool)
    volumes = optional(map(object({
      name                = string
      host_path           = optional(string)
      configure_at_launch = optional(bool)
      docker_volume_configuration = optional(object({
        autoprovision = optional(bool)
        driver        = optional(string)
        driver_opts   = optional(map(string), {})
        labels        = optional(map(string), {})
        scope         = optional(string)
      }))
      efs_volume_configuration = optional(object({
        file_system_id          = string
        root_directory          = optional(string)
        transit_encryption      = optional(string)
        transit_encryption_port = optional(number)
        authorization_config = optional(object({
          access_point_id = optional(string)
          iam             = optional(string)
        }))
      }))
      fsx_windows_file_server_volume_configuration = optional(object({
        file_system_id = string
        root_directory = string
        authorization_config = object({
          credentials_parameter = string
          domain                = string
        })
      }))
      s3files_volume_configuration = optional(object({
        file_system_arn         = string
        access_point_arn        = optional(string)
        root_directory          = optional(string)
        transit_encryption_port = optional(number)
      }))
    })), {})
    tags = optional(map(string), {})
  }))
  default = {}

  validation {
    condition     = alltrue([for t in var.task_definitions : length(t.family) >= 1 && length(t.family) <= 255 && can(regex("^[a-zA-Z0-9_-]+$", t.family))])
    error_message = "family must be 1-255 characters of letters, digits, hyphens and underscores (ECS task definition naming rules)."
  }

  validation {
    condition     = alltrue([for t in var.task_definitions : contains(["awsvpc", "bridge", "host", "none"], t.network_mode)])
    error_message = "network_mode must be one of awsvpc, bridge, host or none (case-sensitive)."
  }

  validation {
    condition     = alltrue([for t in var.task_definitions : alltrue([for c in t.requires_compatibilities : contains(["EC2", "FARGATE", "EXTERNAL", "MANAGED_INSTANCES"], c)])])
    error_message = "requires_compatibilities values must be among EC2, FARGATE, EXTERNAL and MANAGED_INSTANCES (case-sensitive)."
  }

  validation {
    condition     = alltrue([for t in var.task_definitions : t.runtime_platform == null || t.runtime_platform.cpu_architecture == null || contains(["X86_64", "ARM64"], t.runtime_platform.cpu_architecture)])
    error_message = "runtime_platform.cpu_architecture must be X86_64 or ARM64 (case-sensitive)."
  }

  validation {
    condition     = alltrue([for t in var.task_definitions : can(jsondecode(t.container_definitions))])
    error_message = "container_definitions must be a valid JSON container definition document (build it with jsonencode() consumer-side)."
  }

  validation {
    condition     = alltrue([for t in var.task_definitions : can(jsondecode(t.container_definitions)[0])])
    error_message = "container_definitions must be a JSON array with at least one container object (a JSON object or scalar is rejected)."
  }

  validation {
    condition     = alltrue([for t in var.task_definitions : try(length(jsondecode(t.container_definitions)) > 0, false)])
    error_message = "container_definitions must decode to a non-empty list of container definition objects."
  }

  validation {
    condition = alltrue([
      for t in var.task_definitions : alltrue([
        for container in try([for c in jsondecode(t.container_definitions) : c], []) :
        try(can(regex("\\S", tostring(container.name))) && can(regex("\\S", tostring(container.image))), false)
      ])
    ])
    error_message = "container_definitions: every container needs non-empty name and image strings (the API rejects unknown or unnamed containers)."
  }

  validation {
    condition     = alltrue([for t in var.task_definitions : !contains(t.requires_compatibilities, "FARGATE") || (t.cpu != null && t.memory != null && t.network_mode == "awsvpc")])
    error_message = "FARGATE task definitions require cpu, memory and network_mode = awsvpc (the API rejects FARGATE task defs without cpu/memory/awsvpc)."
  }

  validation {
    condition     = alltrue([for t in var.task_definitions : t.ephemeral_storage == null || (t.ephemeral_storage.size_in_gib >= 21 && t.ephemeral_storage.size_in_gib <= 200)])
    error_message = "ephemeral_storage.size_in_gib must be between 21 and 200 GiB (FARGATE ephemeral storage limits)."
  }

  validation {
    condition     = alltrue([for t in var.task_definitions : alltrue([for v in t.volumes : length(v.name) >= 1 && length(v.name) <= 255 && can(regex("^[a-zA-Z0-9_-]+$", v.name))])])
    error_message = "volume name must be 1-255 characters of letters, digits, hyphens and underscores."
  }

  validation {
    condition = alltrue([for t in var.task_definitions : alltrue([
      for v in t.volumes :
      length(compact([
        v.host_path == null ? "" : "host_path",
        v.docker_volume_configuration == null ? "" : "docker",
        v.efs_volume_configuration == null ? "" : "efs",
        v.fsx_windows_file_server_volume_configuration == null ? "" : "fsx",
        v.s3files_volume_configuration == null ? "" : "s3files",
        v.configure_at_launch == true ? "launch" : "",
      ])) <= 1
    ])])
    error_message = "each volume takes at most one backend: host_path, docker_volume_configuration, efs_volume_configuration, fsx_windows_file_server_volume_configuration, s3files_volume_configuration or configure_at_launch."
  }

  validation {
    condition     = alltrue([for t in var.task_definitions : length([for v in t.volumes : v if v.configure_at_launch == true]) <= 1])
    error_message = "a task definition can configure at most one volume at launch (ECS limit for EBS volumes)."
  }

  validation {
    condition     = alltrue([for t in var.task_definitions : alltrue([for v in t.volumes : v.docker_volume_configuration == null || v.docker_volume_configuration.scope == null || contains(["task", "shared"], v.docker_volume_configuration.scope)])])
    error_message = "docker_volume_configuration.scope must be task or shared (case-sensitive)."
  }

  validation {
    condition     = alltrue([for t in var.task_definitions : alltrue([for v in t.volumes : try(v.efs_volume_configuration.transit_encryption, null) == null || contains(["ENABLED", "DISABLED"], v.efs_volume_configuration.transit_encryption)])])
    error_message = "efs_volume_configuration.transit_encryption must be ENABLED or DISABLED (case-sensitive)."
  }

  validation {
    condition = alltrue([for t in var.task_definitions : alltrue([
      for v in t.volumes :
      v.efs_volume_configuration == null || v.efs_volume_configuration.authorization_config == null || (
        v.efs_volume_configuration.transit_encryption == "ENABLED" &&
        (v.efs_volume_configuration.authorization_config.iam == null || contains(["ENABLED", "DISABLED"], v.efs_volume_configuration.authorization_config.iam))
      )
    ])])
    error_message = "efs_volume_configuration.authorization_config requires transit_encryption = ENABLED, and iam must be ENABLED or DISABLED."
  }

  validation {
    condition = alltrue([for t in var.task_definitions : alltrue([
      for v in t.volumes :
      v.s3files_volume_configuration == null || v.s3files_volume_configuration.access_point_arn == null || v.s3files_volume_configuration.root_directory == null || v.s3files_volume_configuration.root_directory == "/"
    ])])
    error_message = "s3files_volume_configuration: with access_point_arn set, root_directory must be omitted or \"/\" (the API rejects a subdirectory relative to an access point)."
  }

  validation {
    condition = alltrue([for t in var.task_definitions : alltrue([
      for v in t.volumes :
      v.efs_volume_configuration == null || v.efs_volume_configuration.authorization_config == null || v.efs_volume_configuration.authorization_config.access_point_id == null || v.efs_volume_configuration.root_directory == null || v.efs_volume_configuration.root_directory == "/"
    ])])
    error_message = "efs_volume_configuration: with an access point, root_directory must be omitted or \"/\" (the access point path is enforced)."
  }
}
