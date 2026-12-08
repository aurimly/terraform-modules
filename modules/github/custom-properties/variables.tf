variable "properties" {
  description = "Map of organization custom property definitions keyed by property name."
  type = map(object({
    value_type         = optional(string, "string")
    required           = optional(bool, false)
    description        = optional(string)
    default_value      = optional(string)
    allowed_values     = optional(list(string))
    values_editable_by = optional(string)
  }))
  default = {}

  validation {
    condition = alltrue([
      for entry in values(var.properties) : contains(["string", "single_select", "multi_select", "true_false", "url"], entry.value_type)
    ])
    error_message = "value_type must be one of string, single_select, multi_select, true_false or url."
  }

  validation {
    condition = alltrue([
      for entry in values(var.properties) :
      contains(["single_select", "multi_select"], entry.value_type) ? (
        length(coalesce(entry.allowed_values, [])) > 0
      ) : entry.allowed_values == null
    ])
    error_message = "allowed_values is required for single_select and multi_select properties and must be null otherwise."
  }

  validation {
    condition = alltrue([
      for entry in values(var.properties) :
      entry.value_type != "single_select" ? true : (
        entry.default_value == null ? true : contains(coalesce(entry.allowed_values, []), entry.default_value)
      )
    ])
    error_message = "A single_select default_value must be one of allowed_values."
  }

  validation {
    condition = alltrue([
      for entry in values(var.properties) :
      entry.value_type != "true_false" ? true : (
        entry.default_value == null ? true : contains(["true", "false"], entry.default_value)
      )
    ])
    error_message = "A true_false default_value must be \"true\" or \"false\"."
  }

  validation {
    condition = alltrue([
      for entry in values(var.properties) :
      entry.values_editable_by == null ? true : contains(["org_actors", "org_and_repo_actors"], entry.values_editable_by)
    ])
    error_message = "values_editable_by must be null, org_actors or org_and_repo_actors."
  }
}

variable "repository_properties" {
  description = "Map of repository custom property values keyed by an arbitrary stable identifier (convention \"<repository>:<property>\"). The key is not sent to GitHub."
  type = map(object({
    repository     = string
    property_name  = string
    property_type  = optional(string)
    property_value = list(string)
  }))
  default = {}

  validation {
    condition = alltrue([
      for entry in values(var.repository_properties) :
      contains(["string", "single_select", "multi_select", "true_false", "url"], try(entry.property_type != null ? entry.property_type : lookup(var.properties, entry.property_name, null).value_type, null))
    ])
    error_message = "property_type must be one of string, single_select, multi_select, true_false or url; set it explicitly for properties not defined in var.properties."
  }

  validation {
    condition = alltrue([
      for entry in values(var.repository_properties) :
      lookup(var.properties, entry.property_name, null) == null ? entry.property_type != null : (
        entry.property_type == null || entry.property_type == lookup(var.properties, entry.property_name, null).value_type
      )
    ])
    error_message = "property_type is required when the property is not defined in var.properties, and must match the definition when it is."
  }

  validation {
    condition = alltrue([
      for entry in values(var.repository_properties) :
      try(entry.property_type != null ? entry.property_type : lookup(var.properties, entry.property_name, null).value_type, null) == "multi_select" ? length(entry.property_value) >= 1 : length(entry.property_value) == 1
    ])
    error_message = "multi_select properties take one or more values; every other property type takes exactly one."
  }

  validation {
    condition = alltrue([
      for entry in values(var.repository_properties) : alltrue([
        for value in entry.property_value : length(trimspace(value)) > 0
      ])
    ])
    error_message = "property_value entries must be non-empty strings."
  }

  validation {
    condition = alltrue([
      for entry in values(var.repository_properties) :
      try(entry.property_type != null ? entry.property_type : lookup(var.properties, entry.property_name, null).value_type, null) != "true_false" || alltrue([
        for value in entry.property_value : contains(["true", "false"], value)
      ])
    ])
    error_message = "A true_false property value must be \"true\" or \"false\"."
  }

  validation {
    condition = alltrue([
      for entry in values(var.repository_properties) :
      lookup(var.properties, entry.property_name, null) == null ? true : (
        !contains(["single_select", "multi_select"], lookup(var.properties, entry.property_name, null).value_type) || alltrue([
          for value in entry.property_value : contains(coalesce(try(lookup(var.properties, entry.property_name, null).allowed_values, null), []), value)
        ])
      )
    ])
    error_message = "Repository property values must be in the definition's allowed_values."
  }

  validation {
    condition = alltrue([
      for entry in values(var.repository_properties) : can(regex("^[-a-zA-Z0-9_.]{1,100}$", entry.repository))
    ])
    error_message = "repository must be a valid GitHub repository name."
  }

  validation {
    condition = length(distinct([
      for entry in values(var.repository_properties) : "${entry.repository}:${entry.property_name}"
    ])) == length(var.repository_properties)
    error_message = "The same repository property must not appear under two keys."
  }
}
