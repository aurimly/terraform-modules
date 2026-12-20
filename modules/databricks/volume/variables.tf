variable "volumes" {
  description = "Map of Unity Catalog volumes (databricks_volume) keyed by an arbitrary stable identifier. Each entry creates one managed or external volume inside an existing catalog and schema."
  type = map(object({
    name             = string
    catalog_name     = string
    schema_name      = string
    volume_type      = string
    storage_location = optional(string)
    owner            = optional(string)
    comment          = optional(string)
  }))
  default = {}

  validation {
    condition     = alltrue([for k in keys(var.volumes) : length(trimspace(k)) > 0])
    error_message = "Volume map keys must be non-empty strings."
  }

  validation {
    condition = alltrue([
      for v in values(var.volumes) :
      length(trimspace(v.name)) > 0 && length(trimspace(v.catalog_name)) > 0 && length(trimspace(v.schema_name)) > 0
    ])
    error_message = "Each volume must set non-empty name, catalog_name and schema_name."
  }

  validation {
    condition = alltrue([
      for v in values(var.volumes) :
      !strcontains(v.name, ".") && !strcontains(v.catalog_name, ".") && !strcontains(v.schema_name, ".")
    ])
    error_message = "name, catalog_name and schema_name must not contain '.', which separates the provider ID (catalog.schema.volume) and breaks in-place updates."
  }

  validation {
    condition = length([
      for v in values(var.volumes) :
      "${lower(trimspace(v.catalog_name))}.${lower(trimspace(v.schema_name))}.${lower(trimspace(v.name))}"
      ]) == length(distinct([
        for v in values(var.volumes) :
        "${lower(trimspace(v.catalog_name))}.${lower(trimspace(v.schema_name))}.${lower(trimspace(v.name))}"
    ]))
    error_message = "Volume full names (catalog.schema.name) must be unique case-insensitively within the map."
  }

  validation {
    condition     = alltrue([for v in values(var.volumes) : contains(["MANAGED", "EXTERNAL"], upper(v.volume_type))])
    error_message = "volume_type must be MANAGED or EXTERNAL (case-insensitive)."
  }

  validation {
    condition = alltrue([
      for v in values(var.volumes) :
      upper(v.volume_type) == "EXTERNAL" ? (
        v.storage_location == null ? false : length(trimspace(v.storage_location)) > 0
      ) : v.storage_location == null
    ])
    error_message = "EXTERNAL volumes require a non-blank storage_location; MANAGED volumes must not set storage_location."
  }

  validation {
    condition     = alltrue([for v in values(var.volumes) : v.owner == null ? true : length(trimspace(v.owner)) > 0])
    error_message = "owner must be non-blank when set."
  }
}
