variable "services" {
  description = "Map of ECS services keyed by an arbitrary identifier. Each entry creates one aws_ecs_task_definition and one aws_ecs_service running it."
  type = map(object({
    name    = string
    cluster = string
    task_definition = object({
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
        name      = string
        host_path = optional(string)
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
      })), {})
      tags = optional(map(string), {})
    })
    desired_count      = optional(number, 1)
    desired_count_mode = optional(string, "managed")
    launch_type        = optional(string, "FARGATE")
    capacity_provider_strategy = optional(list(object({
      capacity_provider = string
      weight            = number
      base              = optional(number, 0)
    })), [])
    network_configuration = optional(object({
      subnets            = list(string)
      security_group_ids = optional(list(string), [])
      assign_public_ip   = optional(bool, false)
    }))
    load_balancers = optional(map(object({
      target_group_arn = string
      container_name   = string
      container_port   = number
    })), {})
    service_registries = optional(object({
      registry_arn   = string
      container_name = optional(string)
      container_port = optional(number)
      port           = optional(number)
    }))
    service_connect_configuration = optional(object({
      enabled   = bool
      namespace = optional(string)
      log_configuration = optional(object({
        log_driver = string
        options    = optional(map(string), {})
        secret_options = optional(map(object({
          name       = string
          value_from = string
        })), {})
      }))
      services = optional(map(object({
        port_name             = string
        discovery_name        = optional(string)
        ingress_port_override = optional(number)
        client_alias = object({
          port     = number
          dns_name = optional(string)
        })
      })), {})
    }))
    deployment_maximum_percent         = optional(number, 200)
    deployment_minimum_healthy_percent = optional(number, 100)
    deployment_circuit_breaker = optional(object({
      enable   = bool
      rollback = optional(bool, false)
    }))
    health_check_grace_period_seconds = optional(number)
    platform_version                  = optional(string)
    enable_execute_command            = optional(bool, false)
    force_new_deployment              = optional(bool, false)
    propagate_tags                    = optional(string)
    enable_ecs_managed_tags           = optional(bool)
    tags                              = optional(map(string), {})
  }))
  default = {}

  validation {
    condition     = alltrue([for s in var.services : length(s.name) >= 1 && length(s.name) <= 255 && can(regex("^[a-zA-Z0-9_-]+$", s.name))])
    error_message = "name must be 1-255 characters of letters, digits, hyphens and underscores (ECS service naming rules)."
  }

  validation {
    condition     = alltrue([for s in var.services : length(s.task_definition.family) >= 1 && length(s.task_definition.family) <= 255 && can(regex("^[a-zA-Z0-9_-]+$", s.task_definition.family))])
    error_message = "task_definition.family must be 1-255 characters of letters, digits, hyphens and underscores (ECS task definition naming rules)."
  }

  validation {
    condition     = alltrue([for s in var.services : contains(["awsvpc", "bridge", "host", "none"], s.task_definition.network_mode)])
    error_message = "task_definition.network_mode must be one of awsvpc, bridge, host or none (case-sensitive)."
  }

  validation {
    condition     = alltrue([for s in var.services : alltrue([for c in s.task_definition.requires_compatibilities : contains(["EC2", "FARGATE", "EXTERNAL", "MANAGED_INSTANCES"], c)])])
    error_message = "task_definition.requires_compatibilities values must be among EC2, FARGATE, EXTERNAL and MANAGED_INSTANCES (case-sensitive)."
  }

  validation {
    condition     = alltrue([for s in var.services : contains(["FARGATE", "EC2", "EXTERNAL"], s.launch_type)])
    error_message = "launch_type must be one of FARGATE, EC2 or EXTERNAL (case-sensitive; superseded by capacity_provider_strategy when that is set)."
  }

  validation {
    condition     = alltrue([for s in var.services : s.propagate_tags == null || contains(["SERVICE", "TASK_DEFINITION"], s.propagate_tags)])
    error_message = "propagate_tags must be SERVICE or TASK_DEFINITION (case-sensitive)."
  }

  validation {
    condition     = alltrue([for s in var.services : can(jsondecode(s.task_definition.container_definitions))])
    error_message = "task_definition.container_definitions must be a valid JSON container definition document (build it with jsonencode() consumer-side)."
  }

  validation {
    condition     = alltrue([for s in var.services : try(length(jsondecode(s.task_definition.container_definitions)) > 0, false)])
    error_message = "task_definition.container_definitions must decode to a non-empty list of container definition objects."
  }

  validation {
    condition     = alltrue([for s in var.services : can(jsondecode(s.task_definition.container_definitions)[0])])
    error_message = "task_definition.container_definitions must be a JSON array with at least one container object (a JSON object or scalar is rejected)."
  }

  validation {
    condition = alltrue([
      for s in var.services : alltrue([
        for container in try([for c in jsondecode(s.task_definition.container_definitions) : c], []) :
        try(can(regex("\\S", tostring(container.name))) && can(regex("\\S", tostring(container.image))), false)
      ])
    ])
    error_message = "task_definition.container_definitions: every container needs non-empty name and image strings (the API rejects unknown or unnamed containers)."
  }

  validation {
    condition     = alltrue([for s in var.services : !contains(s.task_definition.requires_compatibilities, "FARGATE") || (s.task_definition.cpu != null && s.task_definition.memory != null && s.task_definition.network_mode == "awsvpc")])
    error_message = "FARGATE task definitions require cpu, memory and network_mode = awsvpc (the API rejects FARGATE task defs without cpu/memory/awsvpc)."
  }

  validation {
    condition     = alltrue([for s in var.services : s.task_definition.network_mode != "awsvpc" || (s.network_configuration != null && length(s.network_configuration.subnets) > 0)])
    error_message = "services running awsvpc task definitions require network_configuration with at least one subnet (the API rejects an awsvpc service without network configuration)."
  }

  validation {
    condition     = alltrue([for s in var.services : s.task_definition.network_mode == "awsvpc" || s.network_configuration == null])
    error_message = "network_configuration is only valid with network_mode = awsvpc (the API rejects network configuration on bridge/host task defs)."
  }

  validation {
    condition = alltrue([
      for s in var.services : alltrue([
        for _, lb in s.load_balancers :
        anytrue([for container in try([for c in jsondecode(s.task_definition.container_definitions) : c], []) : try(container.name == lb.container_name, false)])
      ])
    ])
    error_message = "load_balancers.container_name must reference a container defined in task_definition.container_definitions (the API rejects unknown containers)."
  }

  validation {
    condition     = alltrue([for s in var.services : s.deployment_circuit_breaker == null || !s.deployment_circuit_breaker.rollback || s.deployment_circuit_breaker.enable])
    error_message = "deployment_circuit_breaker.rollback requires deployment_circuit_breaker.enable."
  }

  validation {
    condition     = alltrue([for s in var.services : s.task_definition.ephemeral_storage == null || (s.task_definition.ephemeral_storage.size_in_gib >= 21 && s.task_definition.ephemeral_storage.size_in_gib <= 200)])
    error_message = "task_definition.ephemeral_storage.size_in_gib must be between 21 and 200 GiB (FARGATE ephemeral storage limits)."
  }

  validation {
    condition     = alltrue([for s in var.services : contains(["managed", "external"], s.desired_count_mode)])
    error_message = "desired_count_mode must be managed (Terraform owns desired_count) or external (an autoscaler owns it; the module seeds it at creation only)."
  }

  validation {
    condition     = alltrue([for s in var.services : s.service_registries == null || length(trimspace(s.service_registries.registry_arn)) > 0])
    error_message = "service_registries.registry_arn must not be blank (it is the Cloud Map service ARN)."
  }

  validation {
    condition     = alltrue([for s in var.services : s.service_registries == null || (s.service_registries.container_name == null) == (s.service_registries.container_port == null)])
    error_message = "service_registries.container_name and container_port must be set together (both or neither)."
  }

  validation {
    condition     = alltrue([for s in var.services : s.service_registries == null || s.service_registries.container_name == null || s.service_registries.port == null])
    error_message = "service_registries: use either the container_name/container_port pair or port, not both (the ECS API rejects the combination; awsvpc + SRV may use port alone, bridge/host require the pair)."
  }

  validation {
    condition     = alltrue([for s in var.services : s.service_registries == null || !contains(["bridge", "host"], s.task_definition.network_mode) || (s.service_registries.container_name != null && s.service_registries.container_port != null)])
    error_message = "service_registries: bridge/host task definitions require the container_name and container_port pair (the ECS API rejects a registry without it)."
  }

  validation {
    condition     = alltrue([for s in var.services : s.service_registries == null || !contains(["bridge", "host"], s.task_definition.network_mode) || s.service_registries.port == null])
    error_message = "service_registries.port is only for awsvpc + SRV records; bridge/host services register with container_name and container_port."
  }

  validation {
    condition = alltrue([for s in var.services : s.service_registries == null || (
      (s.service_registries.container_port == null || (s.service_registries.container_port >= 1 && s.service_registries.container_port <= 65535)) &&
      (s.service_registries.port == null || (s.service_registries.port >= 1 && s.service_registries.port <= 65535))
    )])
    error_message = "service_registries ports must be between 1 and 65535."
  }

  validation {
    condition = alltrue([for s in var.services : s.service_connect_configuration == null || s.service_connect_configuration.enabled || (
      length(s.service_connect_configuration.services) == 0 &&
      s.service_connect_configuration.log_configuration == null &&
      s.service_connect_configuration.namespace == null
    )])
    error_message = "service_connect_configuration: with enabled = false, services, log_configuration and namespace must be omitted (the API takes only the enabled flag)."
  }

  validation {
    condition = alltrue([for s in var.services : s.service_connect_configuration == null || alltrue([
      for svc in s.service_connect_configuration.services :
      (svc.ingress_port_override == null || (svc.ingress_port_override >= 1 && svc.ingress_port_override <= 65535 && floor(svc.ingress_port_override) == svc.ingress_port_override)) &&
      (svc.client_alias.port >= 1 && svc.client_alias.port <= 65535 && floor(svc.client_alias.port) == svc.client_alias.port)
    ])])
    error_message = "service_connect_configuration: client_alias.port and ingress_port_override must be integers between 1 and 65535."
  }

  validation {
    condition = alltrue([
      for s in var.services : s.service_connect_configuration == null || alltrue([
        for svc in s.service_connect_configuration.services :
        anytrue([
          for container in try([for c in jsondecode(s.task_definition.container_definitions) : c], []) :
          anytrue([for pm in try(container.portMappings, []) : try(pm.name == svc.port_name, false)])
        ])
      ])
    ])
    error_message = "service_connect_configuration: every services.port_name must match the name of a portMappings entry in task_definition.container_definitions (Service Connect needs a named container port)."
  }

  validation {
    condition = alltrue([for s in var.services : s.service_connect_configuration == null || s.service_connect_configuration.log_configuration == null || alltrue([
      for _, secret in s.service_connect_configuration.log_configuration.secret_options :
      length(trimspace(secret.name)) > 0 && length(trimspace(secret.value_from)) > 0
    ])])
    error_message = "service_connect_configuration.log_configuration.secret_options entries need non-empty name and value_from."
  }
}
