variable "workgroups" {
  description = "Map of Athena workgroups keyed by an arbitrary unique identifier, with optional result, monitoring, encryption and Identity Center configuration."
  type = map(object({
    name          = string
    description   = optional(string)
    state         = optional(string)
    force_destroy = optional(bool, false)
    tags          = optional(map(string), {})
    configuration = optional(object({
      bytes_scanned_cutoff_per_query          = optional(number)
      enable_minimum_encryption_configuration = optional(bool)
      enforce_workgroup_configuration         = optional(bool)
      execution_role                          = optional(string)
      publish_cloudwatch_metrics_enabled      = optional(bool)
      requester_pays_enabled                  = optional(bool)
      customer_content_encryption_configuration = optional(object({
        kms_key = optional(string)
      }))
      engine_version = optional(object({
        selected_engine_version = optional(string)
      }))
      identity_center_configuration = optional(object({
        enable_identity_center       = optional(bool)
        identity_center_instance_arn = optional(string)
      }))
      managed_query_results_configuration = optional(object({
        enabled = optional(bool)
        encryption_configuration = optional(object({
          kms_key = optional(string)
        }))
      }))
      monitoring_configuration = optional(object({
        cloud_watch_logging_configuration = optional(object({
          enabled                = bool
          log_group              = optional(string)
          log_stream_name_prefix = optional(string)
          log_types              = optional(map(set(string)), {})
        }))
        managed_logging_configuration = optional(object({
          enabled = bool
          kms_key = optional(string)
        }))
        s3_logging_configuration = optional(object({
          enabled      = bool
          kms_key      = optional(string)
          log_location = optional(string)
        }))
      }))
      query_results_s3_access_grants_configuration = optional(object({
        authentication_type      = string
        create_user_level_prefix = optional(bool)
        enable_s3_access_grants  = bool
      }))
      result_configuration = optional(object({
        output_location       = optional(string)
        expected_bucket_owner = optional(string)
        acl_configuration = optional(object({
          s3_acl_option = string
        }))
        encryption_configuration = optional(object({
          encryption_option = optional(string)
          kms_key_arn       = optional(string)
        }))
      }))
    }))
  }))
  default = {}

  validation {
    condition = alltrue([
      for w in var.workgroups :
      length(w.name) > 0 && length(w.name) <= 128 && can(regex("^[a-zA-Z0-9._-]+$", w.name))
    ])
    error_message = "name must be 1-128 characters of alphanumerics, underscores, periods and hyphens (Athena workgroup naming rules)."
  }

  validation {
    condition = alltrue([
      for w in var.workgroups :
      w.state == null || contains(["ENABLED", "DISABLED"], w.state)
    ])
    error_message = "state must be ENABLED or DISABLED (or null to use the provider default)."
  }

  validation {
    condition = alltrue([
      for w in var.workgroups :
      w.configuration == null ? true : (
        w.configuration.bytes_scanned_cutoff_per_query == null ? true : (
          w.configuration.bytes_scanned_cutoff_per_query >= 10485760
        )
      )
    ])
    error_message = "configuration.bytes_scanned_cutoff_per_query must be at least 10485760 bytes (10 MB)."
  }

  validation {
    condition = alltrue([
      for w in var.workgroups :
      w.configuration == null ? true : (
        w.configuration.result_configuration == null ? true : (
          w.configuration.result_configuration.encryption_configuration == null ? true : (
            w.configuration.result_configuration.encryption_configuration.encryption_option == null ? true : (
              contains(["SSE_S3", "SSE_KMS", "CSE_KMS"], w.configuration.result_configuration.encryption_configuration.encryption_option)
            )
          )
        )
      )
    ])
    error_message = "configuration.result_configuration.encryption_configuration.encryption_option must be SSE_S3, SSE_KMS or CSE_KMS (or null to use the provider default)."
  }

  validation {
    condition = alltrue([
      for w in var.workgroups :
      w.configuration == null ? true : (
        w.configuration.result_configuration == null ? true : (
          w.configuration.result_configuration.encryption_configuration == null ? true : (
            contains(["SSE_KMS", "CSE_KMS"], w.configuration.result_configuration.encryption_configuration.encryption_option) ? (
              w.configuration.result_configuration.encryption_configuration.kms_key_arn != null
            ) : true
          )
        )
      )
    ])
    error_message = "kms_key_arn is required when result_configuration.encryption_configuration.encryption_option is SSE_KMS or CSE_KMS."
  }

  validation {
    condition = alltrue([
      for w in var.workgroups :
      w.configuration == null ? true : (
        w.configuration.result_configuration == null ? true : (
          w.configuration.result_configuration.acl_configuration == null ? true : (
            w.configuration.result_configuration.acl_configuration.s3_acl_option == "BUCKET_OWNER_FULL_CONTROL"
          )
        )
      )
    ])
    error_message = "configuration.result_configuration.acl_configuration.s3_acl_option must be BUCKET_OWNER_FULL_CONTROL (the only supported value)."
  }

  validation {
    condition = alltrue([
      for w in var.workgroups :
      w.configuration == null ? true : (
        w.configuration.query_results_s3_access_grants_configuration == null ? true : (
          w.configuration.query_results_s3_access_grants_configuration.authentication_type == "DIRECTORY_IDENTITY"
        )
      )
    ])
    error_message = "configuration.query_results_s3_access_grants_configuration.authentication_type must be DIRECTORY_IDENTITY (the only supported value)."
  }

  validation {
    condition = alltrue([
      for w in var.workgroups :
      w.configuration == null ? true : (
        w.configuration.query_results_s3_access_grants_configuration == null ? true : (
          w.configuration.identity_center_configuration != null ? (
            w.configuration.identity_center_configuration.enable_identity_center == true
          ) : false
        )
      )
    ])
    error_message = "query_results_s3_access_grants_configuration requires identity_center_configuration with enable_identity_center = true in the same workgroup."
  }
}

variable "capacity_reservations" {
  description = "Map of Athena capacity reservations keyed by an arbitrary unique identifier. Capacity reservations are billable while they exist."
  type = map(object({
    name        = string
    target_dpus = number
    tags        = optional(map(string), {})
    timeouts = optional(object({
      create = optional(string)
      update = optional(string)
      delete = optional(string)
    }))
  }))
  default = {}

  validation {
    condition = alltrue([
      for r in var.capacity_reservations :
      length(r.name) > 0 && length(r.name) <= 128 && can(regex("^[a-zA-Z0-9._-]+$", r.name))
    ])
    error_message = "name must be 1-128 characters of alphanumerics, underscores, periods and hyphens (Athena capacity reservation naming rules)."
  }

  validation {
    condition = alltrue([
      for r in var.capacity_reservations : r.target_dpus >= 24
    ])
    error_message = "target_dpus must be at least 24."
  }
}

variable "named_queries" {
  description = "Map of saved Athena named queries keyed by an arbitrary unique identifier. Each entry targets an in-module workgroup via `workgroup_key`, an external workgroup via `workgroup`, or defaults to the `primary` workgroup."
  type = map(object({
    name          = string
    database      = string
    query         = string
    description   = optional(string)
    workgroup_key = optional(string)
    workgroup     = optional(string)
  }))
  default = {}

  validation {
    condition = alltrue([
      for k, q in var.named_queries :
      length(q.name) > 0 && length(q.database) > 0 && length(q.query) > 0
    ])
    error_message = "name, database and query must all be non-empty."
  }

  validation {
    condition = alltrue([
      for q in var.named_queries :
      q.workgroup_key == null || q.workgroup == null
    ])
    error_message = "each named query must set at most one of workgroup_key (key into var.workgroups) or workgroup (literal workgroup name)."
  }
}
