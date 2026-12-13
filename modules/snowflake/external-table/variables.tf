variable "external_tables" {
  description = "Map of Snowflake external tables keyed by an arbitrary identifier. Each entry creates one snowflake_external_table over an existing stage. Provider preview feature — enable snowflake_external_table_resource in the consumer's provider block."
  type = map(object({
    database    = string
    schema      = string
    name        = string
    location    = string
    file_format = string
    columns = list(object({
      name = string
      type = string
      as   = string
    }))
    partition_by      = optional(list(string))
    pattern           = optional(string)
    table_format      = optional(string)
    auto_refresh      = optional(bool)
    refresh_on_create = optional(bool)
    aws_sns_topic     = optional(string)
    copy_grants       = optional(bool)
    comment           = optional(string)
  }))
  default = {}

  validation {
    condition     = alltrue([for t in var.external_tables : can(regex("^[^|.\"]+$", t.database)) && can(regex("^[^|.\"]+$", t.schema)) && can(regex("^[^|.\"]+$", t.name))])
    error_message = "database, schema and name must not contain \"|\", \" or . (provider limitation on identifiers; values with these characters don't survive apply and break imports)."
  }

  validation {
    condition     = alltrue([for t in var.external_tables : startswith(t.location, "@") && length(trimspace(t.location)) > 1])
    error_message = "location must be the stage reference with its `@` prefix, e.g. \"@DB.SCHEMA.STAGE\" — external tables read from a stage, not a bare bucket URL."
  }

  validation {
    condition     = alltrue([for t in var.external_tables : can(regex("\\S", t.file_format))])
    error_message = "file_format must be a non-blank SQL file-format clause, e.g. \"TYPE = PARQUET\" or \"FORMAT_NAME = 'DB.SCHEMA.FMT'\" (the module sends it verbatim inside FILE_FORMAT (...))."
  }

  validation {
    condition     = alltrue([for t in var.external_tables : length(t.columns) > 0])
    error_message = "columns must define at least one column — external tables require a column list."
  }

  validation {
    condition = alltrue(flatten([
      for t in var.external_tables : [
        for c in t.columns : can(regex("^[^|.\"]+$", c.name))
      ]
    ]))
    error_message = "column names must not contain \"|\", \" or . (provider limitation on identifiers)."
  }

  validation {
    condition = alltrue(flatten([
      for t in var.external_tables : [
        for key, c in t.columns : [
          for other_key, n in t.columns :
          key == other_key || upper(c.name) != upper(n.name)
        ]
      ]
    ]))
    error_message = "column names must be unique within each external table, case-insensitively."
  }

  validation {
    condition     = alltrue([for t in var.external_tables : t.table_format == null || lower(t.table_format) == "delta"])
    error_message = "table_format only supports \"delta\" (Delta Lake) — leave it unset for standard external tables."
  }

  validation {
    condition = alltrue([
      for t in var.external_tables :
      t.table_format == null || (t.auto_refresh != true && t.refresh_on_create != true)
    ])
    error_message = "Delta Lake external tables cannot auto-refresh — Snowflake requires auto_refresh and refresh_on_create to be false. Leave both unset (the module forces false) or set them to false."
  }

  validation {
    condition = alltrue([
      for t in var.external_tables :
      t.table_format == null || (t.pattern == null && t.aws_sns_topic == null)
    ])
    error_message = "pattern and aws_sns_topic apply to standard external tables only — the provider's Delta Lake create path ignores them, so setting them would silently do nothing."
  }

  validation {
    condition = alltrue([
      for t in var.external_tables :
      t.table_format == null || (
        can(regex("(?i)^\\s*TYPE\\s*=\\s*PARQUET\\b", t.file_format)) ||
        can(regex("(?i)^\\s*FORMAT_NAME\\s*=", t.file_format))
      )
    ])
    error_message = "Delta Lake external tables require a Parquet file format — start the clause with TYPE = PARQUET, or use a FORMAT_NAME clause (the named format's underlying type is not verified locally)."
  }

  validation {
    condition = alltrue(flatten([
      for key, t in var.external_tables : [
        for other_key, n in var.external_tables :
        key == other_key || upper(t.database) != upper(n.database) || upper(t.schema) != upper(n.schema) || upper(t.name) != upper(n.name)
      ]
    ]))
    error_message = "external table names must be unique within each (database, schema), case-insensitively — two entries sharing a (database, schema, name) triple conflict at apply."
  }
}
