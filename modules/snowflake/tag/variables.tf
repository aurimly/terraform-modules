variable "tags" {
  description = "Map of Snowflake tags keyed by an arbitrary identifier. Each entry creates one snowflake_tag."
  type = map(object({
    database               = string
    schema                 = string
    name                   = string
    comment                = optional(string)
    ordered_allowed_values = optional(list(string))
    no_allowed_values      = optional(bool)
    propagate              = optional(string)
    on_conflict = optional(object({
      allowed_values_sequence = optional(bool)
      custom_value            = optional(string)
    }))
    masking_policies = optional(list(string))
  }))
  default = {}

  validation {
    condition = alltrue([
      for t in var.tags :
      length(trimspace(t.database)) > 0 && length(trimspace(t.schema)) > 0 && length(trimspace(t.name)) > 0 &&
      can(regex("^[^|.\"]+$", t.database)) && can(regex("^[^|.\"]+$", t.schema)) && can(regex("^[^|.\"]+$", t.name))
    ])
    error_message = "database, schema and name must be non-empty and must not contain \"|\", \" or . (provider limitation on identifiers; values with these characters don't survive apply and break imports)."
  }

  validation {
    condition = alltrue(flatten([
      for key, t in var.tags : [
        for other_key, o in var.tags :
        key == other_key || upper(t.database) != upper(o.database) || upper(t.schema) != upper(o.schema) || upper(t.name) != upper(o.name)
      ]
    ]))
    error_message = "tag (database, schema, name) triples must be unique case-insensitively — two entries sharing a triple conflict at apply."
  }

  validation {
    condition = alltrue([
      for t in var.tags :
      t.ordered_allowed_values == null || length(t.ordered_allowed_values) > 0
    ])
    error_message = "ordered_allowed_values, when set, must be a non-empty list (empty strings inside the list are valid values; do not use an empty list to mean no values — use no_allowed_values with the experiment)."
  }

  validation {
    condition = alltrue([
      for t in var.tags :
      t.no_allowed_values == null || (t.no_allowed_values == true && t.ordered_allowed_values == null)
    ])
    error_message = "no_allowed_values, when set, must be true and cannot be combined with ordered_allowed_values (omit instead of setting false). Requires experimental_features_enabled = [\"TAGS_ALLOW_EMPTY_ALLOWED_VALUES\"] at the consumer provider or create fails."
  }

  validation {
    condition = alltrue([
      for t in var.tags :
      t.propagate == null || contains(["NONE", "ON_DEPENDENCY", "ON_DATA_MOVEMENT", "ON_DEPENDENCY_AND_DATA_MOVEMENT"], upper(t.propagate))
    ])
    error_message = "propagate must be one of NONE, ON_DEPENDENCY, ON_DATA_MOVEMENT or ON_DEPENDENCY_AND_DATA_MOVEMENT (case-insensitive)."
  }

  validation {
    condition = alltrue([
      for t in var.tags : t.on_conflict == null ? true : (
        t.propagate != null &&
        (t.on_conflict.allowed_values_sequence == null || t.on_conflict.allowed_values_sequence == true) &&
        ((t.on_conflict.allowed_values_sequence == true ? 1 : 0) + (t.on_conflict.custom_value != null ? 1 : 0) == 1) &&
        (t.on_conflict.custom_value == null || length(trimspace(t.on_conflict.custom_value)) > 0) &&
        (t.on_conflict.allowed_values_sequence != true || t.ordered_allowed_values != null)
      )
    ])
    error_message = "on_conflict requires propagate, sets exactly one of allowed_values_sequence = true (which requires ordered_allowed_values) or a non-blank custom_value; explicit false is rejected."
  }

  validation {
    condition = alltrue([
      for t in var.tags : t.masking_policies == null || (
        length(t.masking_policies) > 0 &&
        alltrue([for p in t.masking_policies : length(trimspace(p)) > 0])
      )
    ])
    error_message = "masking_policies, when set, must be a non-empty list of non-blank masking policy names."
  }
}

variable "tag_associations" {
  description = "Map of Snowflake tag associations keyed by an arbitrary identifier. Each entry creates one snowflake_tag_association."
  type = map(object({
    tag_key            = optional(string)
    tag_id             = optional(string)
    object_type        = string
    object_identifiers = list(string)
    tag_value          = string
    skip_validation    = optional(bool, true)
  }))
  default = {}

  validation {
    condition = alltrue([
      for a in var.tag_associations :
      (a.tag_key != null ? 1 : 0) + (a.tag_id != null ? 1 : 0) == 1
    ])
    error_message = "each tag association must set exactly one of tag_key or tag_id."
  }

  validation {
    condition = alltrue([
      for a in var.tag_associations :
      a.tag_key == null || contains(keys(var.tags), a.tag_key)
    ])
    error_message = "tag association tag_key must name an entry of var.tags."
  }

  validation {
    condition = alltrue([
      for a in var.tag_associations :
      (a.tag_id == null || length(trimspace(a.tag_id)) > 0) &&
      length(trimspace(a.object_type)) > 0 &&
      length(a.object_identifiers) > 0 &&
      alltrue([for id in a.object_identifiers : length(trimspace(id)) > 0])
    ])
    error_message = "tag association requires a non-blank tag_id when set, a non-blank object_type, and a non-empty object_identifiers list without blank entries."
  }

  validation {
    condition = alltrue([
      for a in var.tag_associations : can(regex("^[^|]*$", a.tag_value))
    ])
    error_message = "tag_value must not contain \"|\" — the provider's import ID parser splits on pipes, so such associations can't be imported."
  }

  validation {
    condition = alltrue(flatten([
      for key, a in var.tag_associations : [
        for other_key, o in var.tag_associations :
        key == other_key || (
          (a.tag_key != null ? try(upper(format("%s.%s.%s", var.tags[a.tag_key].database, var.tags[a.tag_key].schema, var.tags[a.tag_key].name)), "") : upper(replace(trimspace(coalesce(a.tag_id, "")), "\"", "")))
          != (o.tag_key != null ? try(upper(format("%s.%s.%s", var.tags[o.tag_key].database, var.tags[o.tag_key].schema, var.tags[o.tag_key].name)), "") : upper(replace(trimspace(coalesce(o.tag_id, "")), "\"", "")))
          || a.tag_value != o.tag_value
          || lookup({
            "TABLE"          = "TABLE", "VIEW" = "TABLE", "MATERIALIZED VIEW" = "TABLE",
            "EXTERNAL TABLE" = "TABLE", "EVENT TABLE" = "TABLE", "INTERACTIVE TABLE" = "TABLE",
            "FUNCTION"       = "FUNCTION", "EXTERNAL FUNCTION" = "FUNCTION",
            "COLUMN"         = "COLUMN", "ICEBERG TABLE COLUMN" = "COLUMN",
            "AGENT"          = "AGENT", "CORTEX AGENT" = "AGENT"
          }, upper(trimspace(a.object_type)), upper(trimspace(a.object_type)))
          != lookup({
            "TABLE"          = "TABLE", "VIEW" = "TABLE", "MATERIALIZED VIEW" = "TABLE",
            "EXTERNAL TABLE" = "TABLE", "EVENT TABLE" = "TABLE", "INTERACTIVE TABLE" = "TABLE",
            "FUNCTION"       = "FUNCTION", "EXTERNAL FUNCTION" = "FUNCTION",
            "COLUMN"         = "COLUMN", "ICEBERG TABLE COLUMN" = "COLUMN",
            "AGENT"          = "AGENT", "CORTEX AGENT" = "AGENT"
          }, upper(trimspace(o.object_type)), upper(trimspace(o.object_type)))
        )
      ]
    ]))
    error_message = "tag association (tag identity, tag_value, effective object_type) tuples must be unique across entries; object_type aliases (VIEW/TABLE, MATERIALIZED VIEW/TABLE, EXTERNAL FUNCTION/FUNCTION, COLUMN/ICEBERG TABLE COLUMN, AGENT/CORTEX AGENT) are treated as the same provider domain, and a tag identity is normalized by trimming, stripping quotes and case-folding."
  }

  validation {
    condition = alltrue([
      for key, a in var.tag_associations : alltrue([
        for other_key, o in var.tag_associations :
        key == other_key ||
        (a.tag_key != null ? try(upper(format("%s.%s.%s", var.tags[a.tag_key].database, var.tags[a.tag_key].schema, var.tags[a.tag_key].name)), "") : upper(replace(trimspace(coalesce(a.tag_id, "")), "\"", "")))
        != (o.tag_key != null ? try(upper(format("%s.%s.%s", var.tags[o.tag_key].database, var.tags[o.tag_key].schema, var.tags[o.tag_key].name)), "") : upper(replace(trimspace(coalesce(o.tag_id, "")), "\"", "")))
        ||
        lookup({
          "TABLE"          = "TABLE", "VIEW" = "TABLE", "MATERIALIZED VIEW" = "TABLE",
          "EXTERNAL TABLE" = "TABLE", "EVENT TABLE" = "TABLE", "INTERACTIVE TABLE" = "TABLE",
          "FUNCTION"       = "FUNCTION", "EXTERNAL FUNCTION" = "FUNCTION",
          "COLUMN"         = "COLUMN", "ICEBERG TABLE COLUMN" = "COLUMN",
          "AGENT"          = "AGENT", "CORTEX AGENT" = "AGENT"
        }, upper(trimspace(a.object_type)), upper(trimspace(a.object_type)))
        != lookup({
          "TABLE"          = "TABLE", "VIEW" = "TABLE", "MATERIALIZED VIEW" = "TABLE",
          "EXTERNAL TABLE" = "TABLE", "EVENT TABLE" = "TABLE", "INTERACTIVE TABLE" = "TABLE",
          "FUNCTION"       = "FUNCTION", "EXTERNAL FUNCTION" = "FUNCTION",
          "COLUMN"         = "COLUMN", "ICEBERG TABLE COLUMN" = "COLUMN",
          "AGENT"          = "AGENT", "CORTEX AGENT" = "AGENT"
        }, upper(trimspace(o.object_type)), upper(trimspace(o.object_type)))
        ||
        length(setintersection(
          toset([for id in a.object_identifiers : upper(replace(trimspace(id), "\"", ""))]),
          toset([for id in o.object_identifiers : upper(replace(trimspace(id), "\"", ""))])
        )) == 0
      ])
    ])
    error_message = "the same object identifier must not appear in two tag_associations with the same tag identity and effective object_type (even with different tag values) — combine identifiers into one entry and move values in a two-step apply."
  }
}
