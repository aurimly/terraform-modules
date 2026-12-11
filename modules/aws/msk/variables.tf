variable "configurations" {
  description = "Map of MSK configuration versions keyed by an arbitrary unique identifier. Each entry creates one `aws_msk_configuration`; clusters reference it by key."
  type = map(object({
    name              = string
    description       = optional(string)
    kafka_versions    = optional(set(string), [])
    server_properties = string
  }))
  default = {}

  validation {
    condition = alltrue([
      for c in var.configurations : length(c.name) > 0 && length(c.name) <= 64 && can(regex("^[a-zA-Z0-9-]+$", c.name))
    ])
    error_message = "configuration name must be 1-64 characters of alphanumerics and hyphens."
  }

  validation {
    condition     = length(distinct([for c in var.configurations : c.name])) == length(var.configurations)
    error_message = "configuration names must be unique."
  }

  validation {
    condition     = alltrue([for c in var.configurations : length(trimspace(c.server_properties)) > 0])
    error_message = "server_properties must be a non-empty properties string."
  }
}

variable "clusters" {
  description = "Map of MSK provisioned clusters keyed by an arbitrary unique identifier. Each entry creates one `aws_msk_cluster`; set `configuration_key` or `configuration_arn` to attach an MSK configuration."
  type = map(object({
    cluster_name           = string
    kafka_version          = string
    number_of_broker_nodes = number
    enhanced_monitoring    = optional(string, "DEFAULT")
    storage_mode           = optional(string)
    tags                   = optional(map(string), {})
    broker_node_group_info = object({
      client_subnets  = set(string)
      instance_type   = string
      security_groups = set(string)
      az_distribution = optional(string, "DEFAULT")
      connectivity_info = optional(object({
        network_type = optional(string)
        public_access = optional(object({
          type = optional(string)
        }))
        vpc_connectivity = optional(object({
          client_authentication = optional(object({
            tls = optional(bool)
            sasl = optional(object({
              iam   = optional(bool)
              scram = optional(bool)
            }))
          }))
        }))
      }))
      storage_info = optional(object({
        ebs_storage_info = optional(object({
          volume_size = optional(number)
          provisioned_throughput = optional(object({
            enabled           = optional(bool)
            volume_throughput = optional(number)
          }))
        }))
      }))
    })
    client_authentication = optional(object({
      unauthenticated = optional(bool)
      sasl = optional(object({
        iam   = optional(bool)
        scram = optional(bool)
      }))
      tls = optional(object({
        certificate_authority_arns = optional(set(string))
      }))
    }))
    configuration_key      = optional(string)
    configuration_arn      = optional(string)
    configuration_revision = optional(number)
    encryption_info = optional(object({
      encryption_at_rest_kms_key_arn = optional(string)
      encryption_in_transit = optional(object({
        client_broker = optional(string)
        in_cluster    = optional(bool)
      }))
    }))
    logging_info = optional(object({
      broker_logs = object({
        cloudwatch_logs = optional(object({
          enabled   = bool
          log_group = optional(string)
        }))
        firehose = optional(object({
          enabled         = bool
          delivery_stream = optional(string)
        }))
        s3 = optional(object({
          enabled = bool
          bucket  = optional(string)
          prefix  = optional(string)
        }))
      })
    }))
    open_monitoring = optional(object({
      prometheus = object({
        jmx_exporter = optional(object({
          enabled_in_broker = bool
        }))
        node_exporter = optional(object({
          enabled_in_broker = bool
        }))
      })
    }))
    rebalancing = optional(object({
      status = string
    }))
    timeouts = optional(object({
      create = optional(string)
      update = optional(string)
      delete = optional(string)
    }))
  }))
  default = {}

  validation {
    condition = alltrue([
      for c in var.clusters : length(c.cluster_name) > 0 && length(c.cluster_name) <= 64 && can(regex("^[a-zA-Z0-9-]+$", c.cluster_name))
    ])
    error_message = "cluster_name must be 1-64 characters of alphanumerics and hyphens."
  }

  validation {
    condition = alltrue([
      for c in var.clusters : c.number_of_broker_nodes > 0 && length(c.broker_node_group_info.client_subnets) > 0
    ])
    error_message = "number_of_broker_nodes must be positive and broker_node_group_info.client_subnets must contain at least one subnet."
  }

  validation {
    condition = alltrue([
      for c in var.clusters :
      length(c.broker_node_group_info.client_subnets) > 0 ? c.number_of_broker_nodes % length(c.broker_node_group_info.client_subnets) == 0 : true
    ])
    error_message = "number_of_broker_nodes must be a multiple of the number of client subnets (one broker per subnet per replicated group)."
  }

  validation {
    condition = alltrue([
      for c in var.clusters :
      c.enhanced_monitoring == null || contains(["DEFAULT", "PER_BROKER", "PER_TOPIC_PER_BROKER", "PER_TOPIC_PER_PARTITION"], c.enhanced_monitoring)
    ])
    error_message = "enhanced_monitoring must be DEFAULT, PER_BROKER, PER_TOPIC_PER_BROKER or PER_TOPIC_PER_PARTITION."
  }

  validation {
    condition = alltrue([
      for c in var.clusters :
      c.storage_mode == null || contains(["LOCAL", "TIERED"], c.storage_mode)
    ])
    error_message = "storage_mode must be LOCAL or TIERED (or null to use the provider default)."
  }

  validation {
    condition = alltrue([
      for c in var.clusters :
      c.broker_node_group_info.az_distribution == null || c.broker_node_group_info.az_distribution == "DEFAULT"
    ])
    error_message = "broker_node_group_info.az_distribution must be DEFAULT."
  }

  validation {
    condition = alltrue([
      for c in var.clusters :
      c.broker_node_group_info.connectivity_info == null ? true : (
        c.broker_node_group_info.connectivity_info.network_type == null || contains(["IPV4", "DUAL"], c.broker_node_group_info.connectivity_info.network_type)
      )
    ])
    error_message = "broker_node_group_info.connectivity_info.network_type must be IPV4 or DUAL."
  }

  validation {
    condition = alltrue([
      for c in var.clusters :
      c.broker_node_group_info.connectivity_info == null ? true : (
        c.broker_node_group_info.connectivity_info.public_access == null ? true : (
          c.broker_node_group_info.connectivity_info.public_access.type == null || contains(["DISABLED", "SERVICE_PROVIDED_EIPS"], c.broker_node_group_info.connectivity_info.public_access.type)
        )
      )
    ])
    error_message = "broker_node_group_info.connectivity_info.public_access.type must be DISABLED or SERVICE_PROVIDED_EIPS."
  }

  validation {
    condition = alltrue([
      for c in var.clusters :
      c.encryption_info == null ? true : (
        c.encryption_info.encryption_in_transit == null ? true : (
          c.encryption_info.encryption_in_transit.client_broker == null || contains(["TLS", "TLS_PLAINTEXT", "PLAINTEXT"], c.encryption_info.encryption_in_transit.client_broker)
        )
      )
    ])
    error_message = "encryption_info.encryption_in_transit.client_broker must be TLS, TLS_PLAINTEXT or PLAINTEXT."
  }

  validation {
    condition = alltrue([
      for c in var.clusters :
      c.rebalancing == null ? true : contains(["ACTIVE", "PAUSED"], c.rebalancing.status)
    ])
    error_message = "rebalancing.status must be ACTIVE or PAUSED."
  }

  validation {
    condition = alltrue([
      for c in var.clusters : !(c.configuration_key != null && c.configuration_arn != null)
    ])
    error_message = "a cluster must set at most one of configuration_key (key into var.configurations) or configuration_arn (existing configuration ARN)."
  }

  validation {
    condition = alltrue([
      for c in var.clusters : c.configuration_revision == null || c.configuration_key != null || c.configuration_arn != null
    ])
    error_message = "configuration_revision requires configuration_key or configuration_arn."
  }

  validation {
    condition = alltrue([
      for c in var.clusters : c.configuration_arn == null || c.configuration_revision != null
    ])
    error_message = "configuration_revision is required when configuration_arn is set (an external configuration has no in-module latest revision to resolve)."
  }
}

variable "serverless_clusters" {
  description = "Map of MSK Serverless clusters keyed by an arbitrary unique identifier. Each entry requires at least two subnets (one per Availability Zone) and accepts up to five security groups."
  type = map(object({
    cluster_name       = string
    subnet_ids         = set(string)
    security_group_ids = optional(set(string), [])
    sasl_iam_enabled   = optional(bool, true)
    tags               = optional(map(string), {})
    timeouts = optional(object({
      create = optional(string)
      delete = optional(string)
    }))
  }))
  default = {}

  validation {
    condition = alltrue([
      for c in var.serverless_clusters : length(c.cluster_name) > 0 && length(c.cluster_name) <= 64 && can(regex("^[a-zA-Z0-9-]+$", c.cluster_name))
    ])
    error_message = "serverless cluster_name must be 1-64 characters of alphanumerics and hyphens."
  }

  validation {
    condition = alltrue([
      for c in var.serverless_clusters : length(c.subnet_ids) >= 2
    ])
    error_message = "serverless clusters require at least two subnet IDs (one per Availability Zone)."
  }

  validation {
    condition = alltrue([
      for c in var.serverless_clusters : length(c.security_group_ids) <= 5
    ])
    error_message = "serverless clusters accept at most five security group IDs."
  }
}
