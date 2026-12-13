variable "catalogs" {
  description = "Map of Unity Catalog catalogs keyed by an arbitrary stable identifier. Each entry creates one databricks_catalog and zero or more nested databricks_schema resources."
  type = map(object({
    name                           = string
    comment                        = optional(string)
    storage_root                   = optional(string)
    owner                          = optional(string)
    isolation_mode                 = optional(string)
    enable_predictive_optimization = optional(string)
    force_destroy                  = optional(bool, false)
    properties                     = optional(map(string), {})
    schemas = optional(map(object({
      name                           = string
      comment                        = optional(string)
      storage_root                   = optional(string)
      owner                          = optional(string)
      enable_predictive_optimization = optional(string)
      force_destroy                  = optional(bool, false)
      properties                     = optional(map(string), {})
    })), {})
  }))
  default = {}

  validation {
    condition     = alltrue([for k in keys(var.catalogs) : length(trimspace(k)) > 0 && !strcontains(k, "/")])
    error_message = "Catalog map keys must be non-empty and must not contain '/', which is the catalog/schema output key separator."
  }

  validation {
    condition = alltrue([
      for c in values(var.catalogs) :
      alltrue([for k in keys(c.schemas) : length(trimspace(k)) > 0 && !strcontains(k, "/")])
    ])
    error_message = "Schema map keys must be non-empty and must not contain '/', which is the catalog/schema output key separator."
  }

  validation {
    condition     = alltrue([for c in values(var.catalogs) : length(trimspace(c.name)) > 0])
    error_message = "Each catalog must set a non-empty name."
  }

  validation {
    condition     = length([for c in values(var.catalogs) : lower(c.name)]) == length(distinct([for c in values(var.catalogs) : lower(c.name)]))
    error_message = "Catalog names must be unique case-insensitively."
  }

  validation {
    condition = alltrue([
      for c in values(var.catalogs) :
      length([for s in values(c.schemas) : lower(s.name)]) == length(distinct([for s in values(c.schemas) : lower(s.name)]))
    ])
    error_message = "Schema names must be unique within each catalog, case-insensitively."
  }

  validation {
    condition = alltrue([
      for c in values(var.catalogs) :
      alltrue([for s in values(c.schemas) : length(trimspace(s.name)) > 0])
    ])
    error_message = "Each schema must set a non-empty name."
  }

  validation {
    condition = alltrue([
      for c in values(var.catalogs) :
      (c.isolation_mode == null || contains(["ISOLATED", "OPEN"], upper(c.isolation_mode))) &&
      (c.enable_predictive_optimization == null || contains(["ENABLE", "DISABLE", "INHERIT"], upper(c.enable_predictive_optimization))) &&
      alltrue([
        for s in values(c.schemas) :
        s.enable_predictive_optimization == null || contains(["ENABLE", "DISABLE", "INHERIT"], upper(s.enable_predictive_optimization))
      ])
    ])
    error_message = "isolation_mode must be ISOLATED or OPEN; enable_predictive_optimization must be ENABLE, DISABLE or INHERIT (catalog and schema level)."
  }

  validation {
    condition = alltrue([
      for c in values(var.catalogs) :
      (c.storage_root == null || length(trimspace(c.storage_root)) > 0) &&
      (c.owner == null || length(trimspace(c.owner)) > 0) &&
      alltrue([
        for s in values(c.schemas) :
        (s.storage_root == null || length(trimspace(s.storage_root)) > 0) &&
        (s.owner == null || length(trimspace(s.owner)) > 0)
      ])
    ])
    error_message = "storage_root and owner must be non-blank when set, at catalog and schema level."
  }
}
