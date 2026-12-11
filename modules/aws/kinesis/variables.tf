variable "streams" {
  description = "Map of Kinesis Data Streams keyed by an arbitrary unique identifier. Set `stream_mode` to `ON_DEMAND` (no `shard_count`) or leave it null/`PROVISIONED` and set `shard_count`."
  type = map(object({
    name                      = string
    shard_count               = optional(number)
    stream_mode               = optional(string)
    retention_period          = optional(number)
    encryption_type           = optional(string)
    kms_key_id                = optional(string)
    enforce_consumer_deletion = optional(bool, false)
    max_record_size_in_kib    = optional(number)
    shard_level_metrics       = optional(set(string), [])
    warm_throughput_mib_ps    = optional(number)
    tags                      = optional(map(string), {})
    timeouts = optional(object({
      create = optional(string)
      update = optional(string)
      delete = optional(string)
    }))
  }))
  default = {}

  validation {
    condition = alltrue([
      for s in var.streams :
      length(s.name) > 0 && length(s.name) <= 128 && can(regex("^[a-zA-Z0-9_.-]+$", s.name))
    ])
    error_message = "name must be 1-128 characters of alphanumerics, underscores, periods and hyphens (Kinesis stream naming rules)."
  }

  validation {
    condition = alltrue([
      for s in var.streams :
      s.stream_mode == null || contains(["PROVISIONED", "ON_DEMAND"], s.stream_mode)
    ])
    error_message = "stream_mode must be one of PROVISIONED or ON_DEMAND (or null to use the provider default PROVISIONED)."
  }

  validation {
    condition = alltrue([
      for s in var.streams :
      s.stream_mode == "ON_DEMAND" ? s.shard_count == null : s.shard_count != null
    ])
    error_message = "shard_count is required for PROVISIONED streams (including the null-default mode) and must be null for ON_DEMAND streams."
  }

  validation {
    condition = alltrue([
      for s in var.streams :
      s.retention_period == null || (s.retention_period >= 24 && s.retention_period <= 8760)
    ])
    error_message = "retention_period must be between 24 and 8760 hours."
  }

  validation {
    condition = alltrue([
      for s in var.streams :
      s.encryption_type == null || contains(["NONE", "KMS"], s.encryption_type)
    ])
    error_message = "encryption_type must be NONE or KMS (or null to use the provider default NONE)."
  }

  validation {
    condition = alltrue([
      for s in var.streams :
      s.encryption_type != "NONE" || s.kms_key_id == null
    ])
    error_message = "kms_key_id must be null when encryption_type is NONE."
  }

  validation {
    condition = alltrue([
      for s in var.streams :
      s.max_record_size_in_kib == null || (s.max_record_size_in_kib >= 1024 && s.max_record_size_in_kib <= 10240)
    ])
    error_message = "max_record_size_in_kib must be between 1024 and 10240 KiB."
  }

  validation {
    condition = alltrue([
      for s in var.streams : s.warm_throughput_mib_ps == null || s.warm_throughput_mib_ps > 0
    ])
    error_message = "warm_throughput_mib_ps must be positive when set."
  }
}

variable "stream_consumers" {
  description = "Map of registered Kinesis stream consumers (enhanced fan-out) keyed by an arbitrary unique identifier. Each entry targets an in-module stream via `stream_key` or an external stream via `stream_arn`."
  type = map(object({
    name       = string
    stream_key = optional(string)
    stream_arn = optional(string)
    tags       = optional(map(string), {})
  }))
  default = {}

  validation {
    condition = alltrue([
      for k, c in var.stream_consumers :
      (c.stream_key != null) != (c.stream_arn != null)
    ])
    error_message = "each stream consumer must set exactly one of stream_key (key into var.streams) or stream_arn (existing stream ARN)."
  }

  validation {
    condition = alltrue([
      for c in var.stream_consumers :
      length(c.name) > 0 && length(c.name) <= 128 && can(regex("^[a-zA-Z0-9_.-]+$", c.name))
    ])
    error_message = "consumer name must be 1-128 characters of alphanumerics, underscores, periods and hyphens (Kinesis consumer naming rules)."
  }

  validation {
    condition = length(distinct([
      for c in var.stream_consumers : "${coalesce(c.stream_key, c.stream_arn)}/${c.name}"
    ])) == length(var.stream_consumers)
    error_message = "consumer names must be unique per stream (two entries may share a name only on different streams)."
  }
}
