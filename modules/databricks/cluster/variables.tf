variable "clusters" {
  description = "Map of Databricks clusters keyed by an arbitrary stable identifier."
  type = map(object({
    cluster_name            = string
    spark_version           = string
    node_type_id            = optional(string)
    driver_node_type_id     = optional(string)
    instance_pool_id        = optional(string)
    driver_instance_pool_id = optional(string)
    num_workers             = optional(number)
    autoscale = optional(object({
      min_workers = number
      max_workers = number
    }))
    autotermination_minutes     = optional(number)
    data_security_mode          = optional(string)
    single_user_name            = optional(string)
    runtime_engine              = optional(string)
    policy_id                   = optional(string)
    apply_policy_default_values = optional(bool)
    custom_tags                 = optional(map(string), {})
    spark_conf                  = optional(map(string), {})
    spark_env_vars              = optional(map(string), {})
    init_scripts = optional(list(object({
      type        = string
      destination = string
    })), [])
    no_wait = optional(bool)
  }))
  default = {}

  validation {
    condition     = alltrue([for k in keys(var.clusters) : length(trimspace(k)) > 0])
    error_message = "Cluster map keys must be non-empty strings."
  }

  validation {
    condition = alltrue([
      for c in values(var.clusters) :
      length(trimspace(c.cluster_name)) > 0 && length(trimspace(c.spark_version)) > 0
    ])
    error_message = "Each cluster must set a non-empty cluster_name and spark_version."
  }

  validation {
    condition = alltrue([
      for c in values(var.clusters) :
      (c.num_workers == null) != (c.autoscale == null)
    ])
    error_message = "Set exactly one of num_workers or autoscale. Policy defaults cannot supply worker counts because the provider force-sends num_workers when autoscale is absent."
  }

  validation {
    condition = alltrue([
      for c in values(var.clusters) :
      (c.num_workers == null || (c.num_workers >= 0 && floor(c.num_workers) == c.num_workers)) &&
      (c.autoscale == null || (
        c.autoscale.min_workers != null &&
        c.autoscale.max_workers != null &&
        c.autoscale.min_workers >= 1 &&
        floor(c.autoscale.min_workers) == c.autoscale.min_workers &&
        floor(c.autoscale.max_workers) == c.autoscale.max_workers &&
        c.autoscale.max_workers > c.autoscale.min_workers
      ))
    ])
    error_message = "num_workers must be a whole number >= 0; autoscale min_workers must be a whole number >= 1 and max_workers a whole number greater than min_workers."
  }

  validation {
    condition = alltrue([
      for c in values(var.clusters) :
      (
        (c.node_type_id != null && c.instance_pool_id == null && c.driver_instance_pool_id == null) ||
        (c.node_type_id == null && c.instance_pool_id != null && c.driver_node_type_id == null) ||
        (c.node_type_id == null && c.instance_pool_id == null && c.policy_id != null && c.apply_policy_default_values == true && c.driver_node_type_id == null && c.driver_instance_pool_id == null)
      ) &&
      (c.node_type_id == null || length(trimspace(c.node_type_id)) > 0) &&
      (c.driver_node_type_id == null || length(trimspace(c.driver_node_type_id)) > 0) &&
      (c.instance_pool_id == null || length(trimspace(c.instance_pool_id)) > 0) &&
      (c.driver_instance_pool_id == null || length(trimspace(c.driver_instance_pool_id)) > 0) &&
      (c.policy_id == null || length(trimspace(c.policy_id)) > 0)
    ])
    error_message = "Use exactly one node-selection shape: node_type_id (optional driver_node_type_id), instance_pool_id (optional driver_instance_pool_id), or policy_id + apply_policy_default_values = true with no node-type/pool fields. A driver pool requires a worker pool; node-type and pool fields conflict."
  }

  validation {
    condition = alltrue([
      for c in values(var.clusters) :
      c.autotermination_minutes == null || (
        floor(c.autotermination_minutes) == c.autotermination_minutes &&
        (c.autotermination_minutes == 0 || (c.autotermination_minutes >= 10 && c.autotermination_minutes <= 10000))
      )
    ])
    error_message = "autotermination_minutes must be a whole number: 0 to disable, or between 10 and 10000."
  }

  validation {
    condition = alltrue([
      for c in values(var.clusters) :
      try(upper(c.data_security_mode), "") == "SINGLE_USER" ? (
        c.single_user_name != null && length(trimspace(c.single_user_name)) > 0
      ) : c.single_user_name == null
    ])
    error_message = "SINGLE_USER clusters require a non-blank single_user_name, and single_user_name is rejected with every other data_security_mode. AAD LEGACY_PASSTHROUGH single-user clusters are out of scope."
  }

  validation {
    condition = alltrue([
      for c in values(var.clusters) :
      c.runtime_engine == null || contains(["PHOTON", "STANDARD"], upper(c.runtime_engine))
    ])
    error_message = "runtime_engine must be PHOTON or STANDARD when set."
  }

  validation {
    condition = alltrue([
      for c in values(var.clusters) :
      length(c.init_scripts) <= 10 &&
      alltrue([
        for s in c.init_scripts :
        contains(["VOLUMES", "WORKSPACE", "S3", "ABFSS", "GCS"], upper(s.type)) &&
        length(trimspace(s.destination)) > 0
      ])
    ])
    error_message = "At most 10 init_scripts are allowed; type must be VOLUMES, WORKSPACE, S3, ABFSS or GCS and destination must be non-blank. FILE scripts are out of scope."
  }

  validation {
    condition = alltrue([
      for c in values(var.clusters) :
      alltrue([for k in keys(c.custom_tags) : length(trimspace(k)) > 0]) &&
      alltrue([for k in keys(c.spark_conf) : length(trimspace(k)) > 0]) &&
      alltrue([for k in keys(c.spark_env_vars) : length(trimspace(k)) > 0])
    ])
    error_message = "custom_tags, spark_conf and spark_env_vars keys must be non-empty strings."
  }
}
