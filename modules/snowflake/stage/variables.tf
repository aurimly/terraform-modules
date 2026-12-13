variable "stages" {
  description = "Map of Snowflake stages keyed by an arbitrary identifier. Each entry creates one typed stage resource selected by type: snowflake_stage_internal, snowflake_stage_external_s3, _external_azure or _external_gcs."
  type = map(object({
    database                 = string
    schema                   = string
    name                     = string
    type                     = string
    url                      = optional(string)
    storage_integration      = optional(string)
    use_privatelink_endpoint = optional(bool)
    comment                  = optional(string)
    file_format = optional(object({
      format_name = string
    }))
    directory = optional(object({
      enable                   = bool
      auto_refresh             = optional(bool)
      refresh_on_create        = optional(bool)
      aws_sns_topic            = optional(string)
      notification_integration = optional(string)
    }))
  }))
  default = {}

  validation {
    condition = alltrue([
      for s in var.stages :
      contains(["INTERNAL", "S3", "AZURE", "GCS"], upper(s.type))
    ])
    error_message = "type must be one of INTERNAL, S3, AZURE or GCS (case-insensitive)."
  }

  validation {
    condition     = alltrue([for s in var.stages : can(regex("^[^|.\"]+$", s.database)) && can(regex("^[^|.\"]+$", s.schema)) && can(regex("^[^|.\"]+$", s.name))])
    error_message = "database, schema and name must not contain \"|\", \" or . (provider limitation on identifiers; values with these characters don't survive apply and break imports)."
  }

  validation {
    condition = alltrue([
      for s in var.stages :
      upper(s.type) == "INTERNAL" ? (s.url == null && s.storage_integration == null && s.use_privatelink_endpoint == null) : (s.url != null && s.storage_integration != null)
    ])
    error_message = "INTERNAL stages take no url, storage_integration or use_privatelink_endpoint; S3, AZURE and GCS stages require both url and storage_integration (raw credentials are not mapped by this module)."
  }

  validation {
    condition = alltrue([
      for s in var.stages :
      s.url == null || (
        upper(s.type) == "S3" ? (
          startswith(s.url, "s3://") || startswith(s.url, "s3gov://") || startswith(s.url, "s3china://")
        ) : startswith(s.url, upper(s.type) == "AZURE" ? "azure://" : "gcs://")
      )
    ])
    error_message = "url must use the scheme of the stage type: s3://, s3gov:// or s3china:// for S3 (public, government and China partitions), azure:// for AZURE, gcs:// for GCS."
  }

  validation {
    condition = alltrue([
      for s in var.stages : s.use_privatelink_endpoint == null || contains(["S3", "AZURE"], upper(s.type))
    ])
    error_message = "use_privatelink_endpoint is only supported on S3 and AZURE stages — GCS and INTERNAL stages have no private-link setting."
  }

  validation {
    condition = alltrue([
      for s in var.stages :
      s.directory == null || (
        (s.directory.aws_sns_topic == null || upper(s.type) == "S3") &&
        (s.directory.notification_integration == null || contains(["AZURE", "GCS"], upper(s.type))) &&
        (s.directory.refresh_on_create == null || upper(s.type) != "INTERNAL")
      )
    ])
    error_message = "directory.aws_sns_topic is S3-only, directory.notification_integration is AZURE/GCS-only, and directory.refresh_on_create is external-stage-only."
  }

  validation {
    condition = alltrue([
      for s in var.stages :
      s.directory == null || s.directory.auto_refresh != true || !contains(["AZURE", "GCS"], upper(s.type)) || (
        s.directory.notification_integration != null && can(regex("\\S", s.directory.notification_integration))
      )
    ])
    error_message = "directory.auto_refresh = true needs a non-blank notification_integration on AZURE and GCS stages (Snowflake requires an event-notification integration there). S3 stages may use an SNS topic or direct notifications instead."
  }

  validation {
    condition     = alltrue([for s in var.stages : s.file_format == null || can(regex("\\S", s.file_format.format_name))])
    error_message = "file_format.format_name must be a non-blank fully qualified name, e.g. \"DATABASE\".\"SCHEMA\".\"FORMAT\" from snowflake/file-format's file_format_fully_qualified_names output."
  }

  validation {
    condition = alltrue(flatten([
      for key, s in var.stages : [
        for other_key, n in var.stages :
        key == other_key || upper(s.database) != upper(n.database) || upper(s.schema) != upper(n.schema) || upper(s.name) != upper(n.name)
      ]
    ]))
    error_message = "stage names must be unique within each (database, schema), case-insensitively — two entries sharing a (database, schema, name) triple conflict at apply."
  }
}
