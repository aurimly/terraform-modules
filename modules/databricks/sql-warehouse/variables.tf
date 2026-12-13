variable "warehouses" {
  description = "Map of Databricks SQL warehouses (databricks_sql_endpoint) keyed by an arbitrary stable identifier."
  type = map(object({
    name                      = string
    cluster_size              = string
    min_num_clusters          = optional(number)
    max_num_clusters          = optional(number)
    auto_stop_mins            = optional(number)
    enable_photon             = optional(bool)
    enable_serverless_compute = optional(bool)
    warehouse_type            = optional(string)
    spot_instance_policy      = optional(string)
    channel                   = optional(string)
    tags                      = optional(map(string), {})
    no_wait                   = optional(bool)
  }))
  default = {}

  validation {
    condition     = alltrue([for k in keys(var.warehouses) : length(trimspace(k)) > 0])
    error_message = "Warehouse map keys must be non-empty strings."
  }

  validation {
    condition     = alltrue([for w in values(var.warehouses) : length(trimspace(w.name)) > 0])
    error_message = "Each warehouse must set a non-empty name."
  }

  validation {
    condition     = length([for w in values(var.warehouses) : lower(w.name)]) == length(distinct([for w in values(var.warehouses) : lower(w.name)]))
    error_message = "Warehouse names must be unique case-insensitively; the API requires unique names."
  }

  validation {
    condition = alltrue([
      for w in values(var.warehouses) :
      contains(["2X-SMALL", "X-SMALL", "SMALL", "MEDIUM", "LARGE", "X-LARGE", "2X-LARGE", "3X-LARGE", "4X-LARGE", "5X-LARGE"], upper(w.cluster_size))
    ])
    error_message = "cluster_size must be 2X-Small, X-Small, Small, Medium, Large, X-Large, 2X-Large, 3X-Large, 4X-Large or 5X-Large (case-insensitive)."
  }

  validation {
    condition = alltrue([
      for w in values(var.warehouses) :
      (w.min_num_clusters == null || (w.min_num_clusters >= 1 && w.min_num_clusters <= 40 && floor(w.min_num_clusters) == w.min_num_clusters)) &&
      (w.max_num_clusters == null || (w.max_num_clusters >= 1 && w.max_num_clusters <= 40 && floor(w.max_num_clusters) == w.max_num_clusters)) &&
      coalesce(w.min_num_clusters, 1) <= coalesce(w.max_num_clusters, 1)
    ])
    error_message = "min_num_clusters and max_num_clusters must be whole numbers between 1 and 40 (provider cap), and the effective minimum must not exceed the effective maximum; omitted counts default to 1."
  }

  validation {
    condition = alltrue([
      for w in values(var.warehouses) :
      w.auto_stop_mins == null || (w.auto_stop_mins >= 0 && floor(w.auto_stop_mins) == w.auto_stop_mins)
    ])
    error_message = "auto_stop_mins must be a non-negative whole number of minutes."
  }

  validation {
    condition = alltrue([
      for w in values(var.warehouses) :
      (w.warehouse_type == null || contains(["PRO", "CLASSIC", "REALTIME"], upper(w.warehouse_type))) &&
      (w.spot_instance_policy == null || contains(["COST_OPTIMIZED", "RELIABILITY_OPTIMIZED"], upper(w.spot_instance_policy))) &&
      (w.channel == null || contains(["CHANNEL_NAME_CURRENT", "CHANNEL_NAME_PREVIEW"], upper(w.channel)))
    ])
    error_message = "warehouse_type must be PRO, CLASSIC or REALTIME; spot_instance_policy must be COST_OPTIMIZED or RELIABILITY_OPTIMIZED; channel must be CHANNEL_NAME_CURRENT or CHANNEL_NAME_PREVIEW."
  }

  validation {
    condition = alltrue([
      for w in values(var.warehouses) :
      try(upper(w.warehouse_type), "") != "REALTIME" ? true : (
        (w.min_num_clusters == null || w.min_num_clusters == 1) &&
        (w.max_num_clusters == null || w.max_num_clusters == 1) &&
        (w.enable_photon == null || w.enable_photon == true) &&
        (w.enable_serverless_compute == null || w.enable_serverless_compute == true) &&
        (w.spot_instance_policy == null || upper(w.spot_instance_policy) == "COST_OPTIMIZED") &&
        (w.auto_stop_mins == null || w.auto_stop_mins == 0 || w.auto_stop_mins >= 5)
      )
    ])
    error_message = "REALTIME warehouses require cluster counts of 1, Photon and serverless enabled, COST_OPTIMIZED spot policy when set, and auto_stop_mins 0 or at least 5."
  }

  validation {
    condition = alltrue([
      for w in values(var.warehouses) :
      !(w.enable_serverless_compute == true && try(upper(w.warehouse_type), "") == "CLASSIC")
    ])
    error_message = "enable_serverless_compute = true cannot be combined with an explicit warehouse_type = CLASSIC; serverless PRO/CLASSIC warehouses must use PRO."
  }

  validation {
    condition = alltrue([
      for w in values(var.warehouses) :
      alltrue([for k in keys(w.tags) : length(trimspace(k)) > 0])
    ])
    error_message = "Tag keys must be non-empty strings."
  }
}
