variable "groups" {
  description = "Map of module-created account-level Databricks groups (databricks_group) keyed by an arbitrary stable identifier. Requires a conventional account-level provider; membership management, import and adoption of existing groups are unsupported."
  type = map(object({
    display_name = string
    external_id  = optional(string)
  }))
  default = {}

  validation {
    condition     = var.groups == null ? false : alltrue([for k in keys(var.groups) : length(trimspace(k)) > 0])
    error_message = "Group map keys must be non-empty strings."
  }

  validation {
    condition = var.groups == null ? false : alltrue([
      for g in values(var.groups) :
      g == null ? false : (
        g.display_name == null ? false : (
          length(trimspace(g.display_name)) > 0 &&
          (g.external_id == null ? true : length(trimspace(g.external_id)) > 0)
        )
      )
    ])
    error_message = "Each group must set a non-empty display_name; external_id must be non-blank when set."
  }

  validation {
    condition = var.groups == null ? false : alltrue([
      for g in values(var.groups) :
      g == null ? false : (
        g.display_name == null ? false :
        !contains(["users", "admins"], lower(trimspace(g.display_name)))
      )
    ])
    error_message = "Group display_name must not be the reserved Built-in group name users or admins (case-insensitive)."
  }

  validation {
    condition = var.groups == null ? false : length([
      for g in values(var.groups) :
      g == null ? "" : (g.display_name == null ? "" : lower(trimspace(g.display_name)))
      ]) == length(distinct([
        for g in values(var.groups) :
        g == null ? "" : (g.display_name == null ? "" : lower(trimspace(g.display_name)))
    ]))
    error_message = "Group display_name values must be unique case-insensitively within the map."
  }
}
