locals {
  table_database_names = {
    for k, t in var.tables : k => t.database_key != null ? try(aws_glue_catalog_database.database[t.database_key].name, null) : t.database_name
  }

  crawler_database_names = {
    for k, c in var.crawlers : k => c.database_key != null ? try(aws_glue_catalog_database.database[c.database_key].name, null) : c.database_name
  }
}

resource "aws_glue_catalog_database" "database" {
  for_each = var.databases

  name         = each.value.name
  description  = each.value.description
  location_uri = each.value.location_uri
  catalog_id   = each.value.catalog_id
  parameters   = each.value.parameters

  tags = merge(each.value.tags, { Name = each.value.name })

  dynamic "create_table_default_permission" {
    for_each = each.value.create_table_default_permissions
    content {
      permissions = create_table_default_permission.value.permissions

      dynamic "principal" {
        for_each = create_table_default_permission.value.principal != null ? [create_table_default_permission.value.principal] : []
        content {
          data_lake_principal_identifier = principal.value.data_lake_principal_identifier
        }
      }
    }
  }

  dynamic "federated_database" {
    for_each = each.value.federated_database != null ? [each.value.federated_database] : []
    content {
      connection_name = federated_database.value.connection_name
      identifier      = federated_database.value.identifier
    }
  }

  dynamic "target_database" {
    for_each = each.value.target_database != null ? [each.value.target_database] : []
    content {
      catalog_id    = target_database.value.catalog_id
      database_name = target_database.value.database_name
      region        = target_database.value.region
    }
  }
}

resource "aws_glue_catalog_table" "table" {
  for_each = var.tables

  name               = each.value.name
  database_name      = local.table_database_names[each.key]
  catalog_id         = each.value.catalog_id
  description        = each.value.description
  owner              = each.value.owner
  retention          = each.value.retention
  table_type         = each.value.table_type
  parameters         = each.value.parameters
  view_expanded_text = each.value.view_expanded_text
  view_original_text = each.value.view_original_text

  dynamic "partition_keys" {
    for_each = each.value.partition_keys
    content {
      name       = partition_keys.value.name
      type       = partition_keys.value.type
      comment    = partition_keys.value.comment
      parameters = partition_keys.value.parameters
    }
  }

  dynamic "partition_index" {
    for_each = each.value.partition_indexes
    content {
      index_name = partition_index.value.index_name
      keys       = partition_index.value.keys
    }
  }

  dynamic "storage_descriptor" {
    for_each = each.value.storage_descriptor != null ? [each.value.storage_descriptor] : []
    content {
      location                  = storage_descriptor.value.location
      input_format              = storage_descriptor.value.input_format
      output_format             = storage_descriptor.value.output_format
      compressed                = storage_descriptor.value.compressed
      number_of_buckets         = storage_descriptor.value.number_of_buckets
      bucket_columns            = storage_descriptor.value.bucket_columns
      stored_as_sub_directories = storage_descriptor.value.stored_as_sub_directories
      additional_locations      = storage_descriptor.value.additional_locations
      parameters                = storage_descriptor.value.parameters

      dynamic "columns" {
        for_each = storage_descriptor.value.columns
        content {
          name       = columns.value.name
          type       = columns.value.type
          comment    = columns.value.comment
          parameters = columns.value.parameters
        }
      }

      dynamic "schema_reference" {
        for_each = storage_descriptor.value.schema_reference != null ? [storage_descriptor.value.schema_reference] : []
        content {
          schema_version_number = schema_reference.value.schema_version_number
          schema_version_id     = schema_reference.value.schema_version_id

          dynamic "schema_id" {
            for_each = schema_reference.value.schema_id != null ? [schema_reference.value.schema_id] : []
            content {
              registry_name = schema_id.value.registry_name
              schema_arn    = schema_id.value.schema_arn
              schema_name   = schema_id.value.schema_name
            }
          }
        }
      }

      dynamic "ser_de_info" {
        for_each = storage_descriptor.value.ser_de_info != null ? [storage_descriptor.value.ser_de_info] : []
        content {
          name                  = ser_de_info.value.name
          serialization_library = ser_de_info.value.serialization_library
          parameters            = ser_de_info.value.parameters
        }
      }

      dynamic "skewed_info" {
        for_each = storage_descriptor.value.skewed_info != null ? [storage_descriptor.value.skewed_info] : []
        content {
          skewed_column_names               = skewed_info.value.skewed_column_names
          skewed_column_values              = skewed_info.value.skewed_column_values
          skewed_column_value_location_maps = skewed_info.value.skewed_column_value_location_maps
        }
      }

      dynamic "sort_columns" {
        for_each = storage_descriptor.value.sort_columns
        content {
          column     = sort_columns.value.column
          sort_order = sort_columns.value.sort_order
        }
      }
    }
  }

  dynamic "view_definition" {
    for_each = each.value.view_definition != null ? [each.value.view_definition] : []
    content {
      definer            = view_definition.value.definer
      is_protected       = view_definition.value.is_protected
      refresh_seconds    = view_definition.value.refresh_seconds
      last_refresh_type  = view_definition.value.last_refresh_type
      view_version_id    = view_definition.value.view_version_id
      view_version_token = view_definition.value.view_version_token

      dynamic "representations" {
        for_each = view_definition.value.representations
        content {
          dialect               = representations.value.dialect
          dialect_version       = representations.value.dialect_version
          validation_connection = representations.value.validation_connection
          view_original_text    = representations.value.view_original_text
          view_expanded_text    = representations.value.view_expanded_text
        }
      }
    }
  }

  dynamic "open_table_format_input" {
    for_each = each.value.open_table_format_input != null ? [each.value.open_table_format_input] : []
    content {
      dynamic "iceberg_input" {
        for_each = [open_table_format_input.value.iceberg_input]
        content {
          metadata_operation = iceberg_input.value.metadata_operation
          version            = iceberg_input.value.version

          dynamic "iceberg_table_input" {
            for_each = iceberg_input.value.iceberg_table_input != null ? [iceberg_input.value.iceberg_table_input] : []
            content {
              location   = iceberg_table_input.value.location
              properties = iceberg_table_input.value.properties

              dynamic "partition_spec" {
                for_each = iceberg_table_input.value.partition_spec != null ? [iceberg_table_input.value.partition_spec] : []
                content {
                  spec_id = partition_spec.value.spec_id

                  dynamic "fields" {
                    for_each = partition_spec.value.fields
                    content {
                      field_id  = fields.value.field_id
                      name      = fields.value.name
                      source_id = fields.value.source_id
                      transform = fields.value.transform
                    }
                  }
                }
              }

              dynamic "schema" {
                for_each = [iceberg_table_input.value.schema]
                content {
                  schema_id            = schema.value.schema_id
                  identifier_field_ids = schema.value.identifier_field_ids
                  type                 = schema.value.type

                  dynamic "fields" {
                    for_each = schema.value.fields
                    content {
                      id              = fields.value.id
                      name            = fields.value.name
                      type            = fields.value.type
                      required        = fields.value.required
                      doc             = fields.value.doc
                      initial_default = fields.value.initial_default
                      write_default   = fields.value.write_default
                    }
                  }
                }
              }

              dynamic "sort_order" {
                for_each = iceberg_table_input.value.sort_order != null ? [iceberg_table_input.value.sort_order] : []
                content {
                  order_id = sort_order.value.order_id

                  dynamic "fields" {
                    for_each = sort_order.value.fields
                    content {
                      source_id  = fields.value.source_id
                      transform  = fields.value.transform
                      direction  = fields.value.direction
                      null_order = fields.value.null_order
                    }
                  }
                }
              }
            }
          }
        }
      }
    }
  }

  dynamic "target_table" {
    for_each = each.value.target_table != null ? [each.value.target_table] : []
    content {
      catalog_id    = target_table.value.catalog_id
      database_name = target_table.value.database_name
      name          = target_table.value.name
      region        = target_table.value.region
    }
  }

  lifecycle {
    precondition {
      condition     = each.value.database_key == null ? true : contains(keys(var.databases), each.value.database_key)
      error_message = "table \"${each.key}\": database_key is not a key of the databases map."
    }
  }
}

resource "aws_glue_crawler" "crawler" {
  for_each = var.crawlers

  name                   = each.value.name
  role                   = each.value.role
  database_name          = local.crawler_database_names[each.key]
  description            = each.value.description
  schedule               = each.value.schedule
  classifiers            = each.value.classifiers
  table_prefix           = each.value.table_prefix
  security_configuration = each.value.security_configuration
  configuration          = each.value.configuration

  tags = merge(each.value.tags, { Name = each.value.name })

  dynamic "s3_target" {
    for_each = each.value.s3_targets
    content {
      path                = s3_target.value.path
      connection_name     = s3_target.value.connection_name
      exclusions          = s3_target.value.exclusions
      sample_size         = s3_target.value.sample_size
      event_queue_arn     = s3_target.value.event_queue_arn
      dlq_event_queue_arn = s3_target.value.dlq_event_queue_arn
    }
  }

  dynamic "jdbc_target" {
    for_each = each.value.jdbc_targets
    content {
      connection_name            = jdbc_target.value.connection_name
      path                       = jdbc_target.value.path
      exclusions                 = jdbc_target.value.exclusions
      enable_additional_metadata = jdbc_target.value.enable_additional_metadata
    }
  }

  dynamic "dynamodb_target" {
    for_each = each.value.dynamodb_targets
    content {
      path      = dynamodb_target.value.path
      scan_all  = dynamodb_target.value.scan_all
      scan_rate = dynamodb_target.value.scan_rate
    }
  }

  dynamic "mongodb_target" {
    for_each = each.value.mongodb_targets
    content {
      connection_name = mongodb_target.value.connection_name
      path            = mongodb_target.value.path
      scan_all        = mongodb_target.value.scan_all
    }
  }

  dynamic "catalog_target" {
    for_each = each.value.catalog_targets
    content {
      database_name       = catalog_target.value.database_name
      tables              = catalog_target.value.tables
      connection_name     = catalog_target.value.connection_name
      event_queue_arn     = catalog_target.value.event_queue_arn
      dlq_event_queue_arn = catalog_target.value.dlq_event_queue_arn
    }
  }

  dynamic "delta_target" {
    for_each = each.value.delta_targets
    content {
      delta_tables              = delta_target.value.delta_tables
      write_manifest            = delta_target.value.write_manifest
      connection_name           = delta_target.value.connection_name
      create_native_delta_table = delta_target.value.create_native_delta_table
    }
  }

  dynamic "hudi_target" {
    for_each = each.value.hudi_targets
    content {
      paths                   = hudi_target.value.paths
      maximum_traversal_depth = hudi_target.value.maximum_traversal_depth
      connection_name         = hudi_target.value.connection_name
      exclusions              = hudi_target.value.exclusions
    }
  }

  dynamic "iceberg_target" {
    for_each = each.value.iceberg_targets
    content {
      paths                   = iceberg_target.value.paths
      maximum_traversal_depth = iceberg_target.value.maximum_traversal_depth
      connection_name         = iceberg_target.value.connection_name
      exclusions              = iceberg_target.value.exclusions
    }
  }

  dynamic "schema_change_policy" {
    for_each = each.value.schema_change_policy != null ? [each.value.schema_change_policy] : []
    content {
      delete_behavior = schema_change_policy.value.delete_behavior
      update_behavior = schema_change_policy.value.update_behavior
    }
  }

  dynamic "recrawl_policy" {
    for_each = each.value.recrawl_policy != null ? [each.value.recrawl_policy] : []
    content {
      recrawl_behavior = recrawl_policy.value.recrawl_behavior
    }
  }

  dynamic "lineage_configuration" {
    for_each = each.value.lineage_configuration != null ? [each.value.lineage_configuration] : []
    content {
      crawler_lineage_settings = lineage_configuration.value.crawler_lineage_settings
    }
  }

  dynamic "lake_formation_configuration" {
    for_each = each.value.lake_formation_configuration != null ? [each.value.lake_formation_configuration] : []
    content {
      account_id                     = lake_formation_configuration.value.account_id
      use_lake_formation_credentials = lake_formation_configuration.value.use_lake_formation_credentials
    }
  }

  lifecycle {
    precondition {
      condition     = each.value.database_key == null ? true : contains(keys(var.databases), each.value.database_key)
      error_message = "crawler \"${each.key}\": database_key is not a key of the databases map."
    }
  }
}

resource "aws_glue_job" "job" {
  for_each = var.jobs

  name                      = each.value.name
  role_arn                  = each.value.role_arn
  description               = each.value.description
  glue_version              = each.value.glue_version
  worker_type               = each.value.worker_type
  number_of_workers         = each.value.number_of_workers
  max_capacity              = each.value.max_capacity
  execution_class           = each.value.execution_class
  job_mode                  = each.value.job_mode
  job_run_queuing_enabled   = each.value.job_run_queuing_enabled
  maintenance_window        = each.value.maintenance_window
  max_retries               = each.value.max_retries
  timeout                   = each.value.timeout
  connections               = each.value.connections
  default_arguments         = each.value.default_arguments
  non_overridable_arguments = each.value.non_overridable_arguments
  security_configuration    = each.value.security_configuration

  tags = merge(each.value.tags, { Name = each.value.name })

  command {
    script_location = each.value.command.script_location
    name            = each.value.command.name
    python_version  = each.value.command.python_version
    runtime         = each.value.command.runtime
  }

  dynamic "execution_property" {
    for_each = each.value.execution_property != null ? [each.value.execution_property] : []
    content {
      max_concurrent_runs = execution_property.value.max_concurrent_runs
    }
  }

  dynamic "notification_property" {
    for_each = each.value.notification_property != null ? [each.value.notification_property] : []
    content {
      notify_delay_after = notification_property.value.notify_delay_after
    }
  }

  dynamic "source_control_details" {
    for_each = each.value.source_control_details != null ? [each.value.source_control_details] : []
    content {
      auth_strategy  = source_control_details.value.auth_strategy
      auth_token     = source_control_details.value.auth_token
      branch         = source_control_details.value.branch
      folder         = source_control_details.value.folder
      last_commit_id = source_control_details.value.last_commit_id
      owner          = source_control_details.value.owner
      provider       = source_control_details.value.provider
      repository     = source_control_details.value.repository
    }
  }
}
