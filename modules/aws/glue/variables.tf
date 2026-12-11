variable "databases" {
  description = "Map of AWS Glue Data Catalog databases keyed by an arbitrary unique identifier, with optional table default permissions and federated/target database configuration."
  type = map(object({
    name         = string
    description  = optional(string)
    location_uri = optional(string)
    catalog_id   = optional(string)
    parameters   = optional(map(string), {})
    tags         = optional(map(string), {})
    create_table_default_permissions = optional(list(object({
      permissions = optional(set(string), [])
      principal = optional(object({
        data_lake_principal_identifier = optional(string)
      }))
    })), [])
    federated_database = optional(object({
      connection_name = optional(string)
      identifier      = optional(string)
    }))
    target_database = optional(object({
      catalog_id    = string
      database_name = string
      region        = optional(string)
    }))
  }))
  default = {}

  validation {
    condition = alltrue([
      for d in var.databases : length(d.name) > 0 && length(d.name) <= 255
    ])
    error_message = "database name must be non-empty and at most 255 characters."
  }
}

variable "tables" {
  description = "Map of Glue Data Catalog tables keyed by an arbitrary unique identifier. Each entry targets an in-module database via `database_key` or an external database via `database_name`."
  type = map(object({
    name               = string
    database_key       = optional(string)
    database_name      = optional(string)
    catalog_id         = optional(string)
    description        = optional(string)
    owner              = optional(string)
    retention          = optional(number)
    table_type         = optional(string)
    parameters         = optional(map(string), {})
    view_expanded_text = optional(string)
    view_original_text = optional(string)
    partition_keys = optional(list(object({
      name       = string
      type       = optional(string)
      comment    = optional(string)
      parameters = optional(map(string), {})
    })), [])
    partition_indexes = optional(list(object({
      index_name = string
      keys       = list(string)
    })), [])
    storage_descriptor = optional(object({
      location                  = optional(string)
      input_format              = optional(string)
      output_format             = optional(string)
      compressed                = optional(bool)
      number_of_buckets         = optional(number)
      bucket_columns            = optional(list(string))
      stored_as_sub_directories = optional(bool)
      additional_locations      = optional(list(string))
      parameters                = optional(map(string), {})
      columns = optional(list(object({
        name       = string
        type       = optional(string)
        comment    = optional(string)
        parameters = optional(map(string), {})
      })), [])
      schema_reference = optional(object({
        schema_version_number = number
        schema_version_id     = optional(string)
        schema_id = optional(object({
          registry_name = optional(string)
          schema_arn    = optional(string)
          schema_name   = optional(string)
        }))
      }))
      ser_de_info = optional(object({
        name                  = optional(string)
        serialization_library = optional(string)
        parameters            = optional(map(string), {})
      }))
      skewed_info = optional(object({
        skewed_column_names               = optional(list(string))
        skewed_column_values              = optional(list(string))
        skewed_column_value_location_maps = optional(map(string))
      }))
      sort_columns = optional(list(object({
        column     = string
        sort_order = number
      })), [])
    }))
    view_definition = optional(object({
      definer            = optional(string)
      is_protected       = optional(bool)
      refresh_seconds    = optional(number)
      last_refresh_type  = optional(string)
      view_version_id    = optional(number)
      view_version_token = optional(string)
      representations = optional(list(object({
        dialect               = optional(string)
        dialect_version       = optional(string)
        validation_connection = optional(string)
        view_original_text    = optional(string)
        view_expanded_text    = optional(string)
      })), [])
    }))
    open_table_format_input = optional(object({
      iceberg_input = object({
        metadata_operation = string
        version            = optional(string)
        iceberg_table_input = optional(object({
          location   = string
          properties = optional(map(string), {})
          partition_spec = optional(object({
            spec_id = optional(number)
            fields = list(object({
              field_id  = optional(number)
              name      = string
              source_id = number
              transform = string
            }))
          }))
          schema = object({
            schema_id            = optional(number)
            identifier_field_ids = optional(list(number))
            type                 = optional(string)
            fields = list(object({
              id              = number
              name            = string
              type            = string
              required        = bool
              doc             = optional(string)
              initial_default = optional(string)
              write_default   = optional(string)
            }))
          })
          sort_order = optional(object({
            order_id = number
            fields = list(object({
              source_id  = number
              transform  = string
              direction  = string
              null_order = string
            }))
          }))
        }))
      })
    }))
    target_table = optional(object({
      catalog_id    = string
      database_name = string
      name          = string
      region        = optional(string)
    }))
  }))
  default = {}

  validation {
    condition = alltrue([
      for t in var.tables : length(t.name) > 0 && length(t.name) <= 255
    ])
    error_message = "table name must be non-empty and at most 255 characters."
  }

  validation {
    condition = alltrue([
      for t in var.tables : (t.database_key != null) != (t.database_name != null)
    ])
    error_message = "each table must set exactly one of database_key (key into var.databases) or database_name (existing database name)."
  }

  validation {
    condition = alltrue([
      for t in var.tables : length(t.partition_indexes) <= 3
    ])
    error_message = "a table supports at most 3 partition indexes (provider limit)."
  }

  validation {
    condition = alltrue([
      for t in var.tables :
      t.open_table_format_input == null ? true : (
        t.open_table_format_input.iceberg_input.metadata_operation == "CREATE"
      )
    ])
    error_message = "open_table_format_input.iceberg_input.metadata_operation must be CREATE (the only supported operation)."
  }

  validation {
    condition = alltrue(flatten([
      for t in var.tables : [
        for f in try(t.open_table_format_input.iceberg_input.iceberg_table_input.sort_order.fields, []) :
        contains(["asc", "desc"], f.direction) && contains(["nulls-first", "nulls-last"], f.null_order)
      ]
    ]))
    error_message = "iceberg sort_order.fields.direction must be asc or desc, and null_order must be nulls-first or nulls-last."
  }

  validation {
    condition = alltrue([
      for t in var.tables :
      t.view_definition != null ? t.view_original_text == null : true
    ])
    error_message = "a table must set at most one of view_definition or view_original_text (both define the view SQL)."
  }

  validation {
    condition = length(distinct([
      for t in var.tables : "${t.database_key != null ? "key" : "name"}:${coalesce(t.database_key, t.database_name)}:${coalesce(t.catalog_id, "default")}/${t.name}"
    ])) == length(var.tables)
    error_message = "table names must be unique per database and catalog (two entries may share a name only in different databases)."
  }
}

variable "crawlers" {
  description = "Map of AWS Glue crawlers keyed by an arbitrary unique identifier. Each entry targets an in-module database via `database_key` or an external database via `database_name`, and must populate at least one target list."
  type = map(object({
    name                   = string
    role                   = string
    database_key           = optional(string)
    database_name          = optional(string)
    description            = optional(string)
    schedule               = optional(string)
    classifiers            = optional(list(string), [])
    table_prefix           = optional(string)
    security_configuration = optional(string)
    configuration          = optional(string)
    tags                   = optional(map(string), {})
    s3_targets = optional(list(object({
      path                = string
      connection_name     = optional(string)
      exclusions          = optional(list(string))
      sample_size         = optional(number)
      event_queue_arn     = optional(string)
      dlq_event_queue_arn = optional(string)
    })), [])
    jdbc_targets = optional(list(object({
      connection_name            = string
      path                       = string
      exclusions                 = optional(list(string))
      enable_additional_metadata = optional(list(string))
    })), [])
    dynamodb_targets = optional(list(object({
      path      = string
      scan_all  = optional(bool)
      scan_rate = optional(number)
    })), [])
    mongodb_targets = optional(list(object({
      connection_name = string
      path            = string
      scan_all        = optional(bool)
    })), [])
    catalog_targets = optional(list(object({
      database_name       = string
      tables              = list(string)
      connection_name     = optional(string)
      event_queue_arn     = optional(string)
      dlq_event_queue_arn = optional(string)
    })), [])
    delta_targets = optional(list(object({
      delta_tables              = set(string)
      write_manifest            = bool
      connection_name           = optional(string)
      create_native_delta_table = optional(bool)
    })), [])
    hudi_targets = optional(list(object({
      paths                   = set(string)
      maximum_traversal_depth = number
      connection_name         = optional(string)
      exclusions              = optional(list(string))
    })), [])
    iceberg_targets = optional(list(object({
      paths                   = set(string)
      maximum_traversal_depth = number
      connection_name         = optional(string)
      exclusions              = optional(list(string))
    })), [])
    schema_change_policy = optional(object({
      delete_behavior = optional(string)
      update_behavior = optional(string)
    }))
    recrawl_policy = optional(object({
      recrawl_behavior = optional(string)
    }))
    lineage_configuration = optional(object({
      crawler_lineage_settings = optional(string)
    }))
    lake_formation_configuration = optional(object({
      account_id                     = optional(string)
      use_lake_formation_credentials = optional(bool)
    }))
  }))
  default = {}

  validation {
    condition = alltrue([
      for c in var.crawlers : length(c.name) > 0 && length(c.name) <= 255
    ])
    error_message = "crawler name must be non-empty and at most 255 characters."
  }

  validation {
    condition = alltrue([
      for c in var.crawlers : (c.database_key != null) != (c.database_name != null)
    ])
    error_message = "each crawler must set exactly one of database_key (key into var.databases) or database_name (existing database name)."
  }

  validation {
    condition = alltrue([
      for c in var.crawlers :
      length(c.s3_targets) + length(c.jdbc_targets) + length(c.dynamodb_targets) + length(c.mongodb_targets) + length(c.catalog_targets) + length(c.delta_targets) + length(c.hudi_targets) + length(c.iceberg_targets) > 0
    ])
    error_message = "each crawler must populate at least one target list (s3_targets, jdbc_targets, dynamodb_targets, mongodb_targets, catalog_targets, delta_targets, hudi_targets or iceberg_targets)."
  }

  validation {
    condition = alltrue([
      for c in var.crawlers :
      c.schema_change_policy == null ? true : (
        c.schema_change_policy.delete_behavior == null || contains(["LOG", "DELETE_FROM_DATABASE", "DEPRECATE_IN_DATABASE"], c.schema_change_policy.delete_behavior)
      )
    ])
    error_message = "schema_change_policy.delete_behavior must be LOG, DELETE_FROM_DATABASE or DEPRECATE_IN_DATABASE."
  }

  validation {
    condition = alltrue([
      for c in var.crawlers :
      c.schema_change_policy == null ? true : (
        c.schema_change_policy.update_behavior == null || contains(["LOG", "UPDATE_IN_DATABASE"], c.schema_change_policy.update_behavior)
      )
    ])
    error_message = "schema_change_policy.update_behavior must be LOG or UPDATE_IN_DATABASE."
  }

  validation {
    condition = alltrue([
      for c in var.crawlers :
      c.recrawl_policy == null ? true : (
        c.recrawl_policy.recrawl_behavior == null || contains(["CRAWL_EVENT_MODE", "CRAWL_EVERYTHING", "CRAWL_NEW_FOLDERS_ONLY"], c.recrawl_policy.recrawl_behavior)
      )
    ])
    error_message = "recrawl_policy.recrawl_behavior must be CRAWL_EVENT_MODE, CRAWL_EVERYTHING or CRAWL_NEW_FOLDERS_ONLY."
  }

  validation {
    condition = alltrue([
      for c in var.crawlers :
      c.lineage_configuration == null ? true : (
        c.lineage_configuration.crawler_lineage_settings == null || contains(["ENABLE", "DISABLE"], c.lineage_configuration.crawler_lineage_settings)
      )
    ])
    error_message = "lineage_configuration.crawler_lineage_settings must be ENABLE or DISABLE."
  }

  validation {
    condition = alltrue(flatten([
      for c in var.crawlers : [
        for t in concat(c.hudi_targets, c.iceberg_targets) :
        t.maximum_traversal_depth >= 1 && t.maximum_traversal_depth <= 20
      ]
    ]))
    error_message = "hudi_targets and iceberg_targets maximum_traversal_depth must be between 1 and 20."
  }
}

variable "jobs" {
  description = "Map of AWS Glue ETL jobs keyed by an arbitrary unique identifier. Each entry requires a command block with the script location."
  type = map(object({
    name     = string
    role_arn = string
    command = object({
      script_location = string
      name            = optional(string)
      python_version  = optional(string)
      runtime         = optional(string)
    })
    description               = optional(string)
    glue_version              = optional(string)
    worker_type               = optional(string)
    number_of_workers         = optional(number)
    max_capacity              = optional(number)
    execution_class           = optional(string)
    job_mode                  = optional(string)
    job_run_queuing_enabled   = optional(bool)
    maintenance_window        = optional(string)
    max_retries               = optional(number)
    timeout                   = optional(number)
    connections               = optional(list(string))
    default_arguments         = optional(map(string))
    non_overridable_arguments = optional(map(string))
    security_configuration    = optional(string)
    tags                      = optional(map(string), {})
    execution_property = optional(object({
      max_concurrent_runs = optional(number)
    }))
    notification_property = optional(object({
      notify_delay_after = optional(number)
    }))
    source_control_details = optional(object({
      auth_strategy  = optional(string)
      auth_token     = optional(string)
      branch         = optional(string)
      folder         = optional(string)
      last_commit_id = optional(string)
      owner          = optional(string)
      provider       = optional(string)
      repository     = optional(string)
    }))
  }))
  default = {}

  validation {
    condition = alltrue([
      for j in var.jobs : length(j.name) > 0 && length(j.name) <= 255
    ])
    error_message = "job name must be non-empty and at most 255 characters."
  }

  validation {
    condition = alltrue([
      for j in var.jobs : length(j.role_arn) > 0 && length(j.command.script_location) > 0
    ])
    error_message = "role_arn and command.script_location must be non-empty."
  }

  validation {
    condition = alltrue([
      for j in var.jobs :
      j.command.name == null || contains(["glueetl", "pythonshell", "glueray", "gluestreaming"], j.command.name)
    ])
    error_message = "command.name must be glueetl, pythonshell, glueray or gluestreaming."
  }

  validation {
    condition = alltrue([
      for j in var.jobs :
      j.worker_type == null || contains(["Standard", "G.025X", "G.1X", "G.2X", "G.4X", "G.8X", "G.12X", "G.16X", "R.1X", "R.2X", "R.4X", "R.8X", "Z.2X"], j.worker_type)
    ])
    error_message = "worker_type must be one of Standard, G.025X, G.1X, G.2X, G.4X, G.8X, G.12X, G.16X, R.1X, R.2X, R.4X, R.8X or Z.2X."
  }

  validation {
    condition = alltrue([
      for j in var.jobs :
      j.execution_class == null || contains(["FLEX", "STANDARD"], j.execution_class)
    ])
    error_message = "execution_class must be FLEX or STANDARD."
  }

  validation {
    condition = alltrue([
      for j in var.jobs :
      j.job_mode == null || contains(["SCRIPT", "NOTEBOOK", "VISUAL"], j.job_mode)
    ])
    error_message = "job_mode must be SCRIPT, NOTEBOOK or VISUAL."
  }

  validation {
    condition = alltrue([
      for j in var.jobs : j.max_capacity == null || j.number_of_workers == null
    ])
    error_message = "a job must set at most one of max_capacity or number_of_workers."
  }

  validation {
    condition = alltrue([
      for j in var.jobs : j.number_of_workers == null || j.worker_type != null
    ])
    error_message = "number_of_workers requires worker_type."
  }
}
