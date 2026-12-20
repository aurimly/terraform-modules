variable "connections" {
  description = "Map of Unity Catalog Lakehouse Federation connections (databricks_connection) keyed by an arbitrary stable identifier. Each entry creates one metastore-level or schema-level connection."
  type = map(object({
    name               = string
    connection_type    = string
    parent             = optional(string)
    comment            = optional(string)
    properties         = optional(map(string), {})
    read_only          = optional(bool)
    owner              = optional(string)
    options            = optional(map(string))
    options_wo         = optional(string)
    options_wo_version = optional(number)
    environment_settings = optional(object({
      environment_version = optional(string)
      java_dependencies   = optional(list(string))
    }))
  }))
  default = {}

  validation {
    condition     = alltrue([for k in keys(var.connections) : length(trimspace(k)) > 0])
    error_message = "Connection map keys must be non-empty strings."
  }

  validation {
    condition = alltrue([
      for c in values(var.connections) :
      length(trimspace(c.name)) > 0 &&
      length(trimspace(c.connection_type)) > 0 &&
      (c.owner == null ? true : length(trimspace(c.owner)) > 0) &&
      (c.properties == null ? true : alltrue([for k in keys(c.properties) : length(trimspace(k)) > 0])) &&
      (c.options == null ? true : alltrue([for k in keys(c.options) : length(trimspace(k)) > 0]))
    ])
    error_message = "Each connection must set a non-empty name and connection_type; owner must be non-blank when set; option and property keys must be non-empty."
  }

  validation {
    condition = alltrue([
      for c in values(var.connections) :
      c.parent == null ? true : (
        length(regexall("^schemas/[^.]+\\.[^.]+$", c.parent)) == 1 &&
        alltrue([
          for part in split(".", replace(c.parent, "schemas/", "")) :
          length(trimspace(part)) > 0
        ])
      )
    ])
    error_message = "parent must be in the form schemas/{catalog}.{schema} (lowercase schemas/ prefix, exactly one dot, both segments non-blank)."
  }

  validation {
    condition = length([
      for c in values(var.connections) :
      "${lower(c.parent == null ? "" : c.parent)}|${lower(c.name)}"
      ]) == length(distinct([
        for c in values(var.connections) :
        "${lower(c.parent == null ? "" : c.parent)}|${lower(c.name)}"
    ]))
    error_message = "Connection names must be unique case-insensitively within their parent (metastore-level names share one namespace; schema-level names share the namespace of their parent schema)."
  }

  validation {
    condition = alltrue([
      for c in values(var.connections) :
      ((c.options_wo == null) == (c.options_wo_version == null)) &&
      (
        c.options_wo_version == null ? true : (
          c.options_wo_version >= 1 && floor(c.options_wo_version) == c.options_wo_version
        )
      ) &&
      (
        c.options_wo == null ? true : try(
          length(keys(jsondecode(c.options_wo))) > 0 &&
          alltrue([
            for k, v in jsondecode(c.options_wo) :
            length(trimspace(k)) > 0 && can(regex("^\"", jsonencode(v))) && length(trimspace(v)) > 0
          ]),
          false
        )
      ) &&
      (
        (c.options == null ? false : length(c.options) > 0) ||
        c.options_wo != null
      ) &&
      (
        c.options_wo == null ? true : try(
          length(setintersection(
            toset(keys(jsondecode(c.options_wo))),
            toset(keys(c.options == null ? {} : c.options))
          )) == 0,
          true
        )
      )
    ])
    error_message = "Each connection needs option keys in options or options_wo. options_wo must be a JSON object of non-empty string keys and values, must be paired with options_wo_version >= 1 (whole number), and must not repeat a key from options; options_wo_version cannot be set without options_wo."
  }

  validation {
    condition = alltrue([
      for c in values(var.connections) :
      c.environment_settings == null ? true : (
        (
          c.environment_settings.environment_version == null ? true :
          length(trimspace(c.environment_settings.environment_version)) > 0
        ) &&
        (
          c.environment_settings.java_dependencies == null ? true : alltrue([
            for d in c.environment_settings.java_dependencies :
            d == null ? false : length(trimspace(d)) > 0
          ])
        )
      )
    ])
    error_message = "environment_settings.environment_version must be non-blank when set, and every java_dependencies entry must be non-blank."
  }
}
