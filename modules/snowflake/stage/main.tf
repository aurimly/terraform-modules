terraform {
  required_providers {
    snowflake = {
      source  = "snowflakedb/snowflake"
      version = ">= 2.19.0"
    }
  }
}

locals {
  internal = { for k, s in var.stages : k => s if upper(s.type) == "INTERNAL" }
  s3       = { for k, s in var.stages : k => s if upper(s.type) == "S3" }
  azure    = { for k, s in var.stages : k => s if upper(s.type) == "AZURE" }
  gcs      = { for k, s in var.stages : k => s if upper(s.type) == "GCS" }
}

resource "snowflake_stage_internal" "internal" {
  for_each = local.internal

  database = each.value.database
  schema   = each.value.schema
  name     = each.value.name
  comment  = each.value.comment

  dynamic "file_format" {
    for_each = each.value.file_format != null ? [each.value.file_format] : []

    content {
      format_name = file_format.value.format_name
    }
  }

  dynamic "directory" {
    for_each = each.value.directory != null ? [each.value.directory] : []

    content {
      enable       = directory.value.enable
      auto_refresh = directory.value.auto_refresh != null ? tostring(directory.value.auto_refresh) : null
    }
  }
}

resource "snowflake_stage_external_s3" "s3" {
  for_each = local.s3

  database                 = each.value.database
  schema                   = each.value.schema
  name                     = each.value.name
  url                      = each.value.url
  storage_integration      = each.value.storage_integration
  use_privatelink_endpoint = each.value.use_privatelink_endpoint != null ? tostring(each.value.use_privatelink_endpoint) : null
  comment                  = each.value.comment

  dynamic "file_format" {
    for_each = each.value.file_format != null ? [each.value.file_format] : []

    content {
      format_name = file_format.value.format_name
    }
  }

  dynamic "directory" {
    for_each = each.value.directory != null ? [each.value.directory] : []

    content {
      enable            = directory.value.enable
      auto_refresh      = directory.value.auto_refresh != null ? tostring(directory.value.auto_refresh) : null
      refresh_on_create = directory.value.refresh_on_create != null ? tostring(directory.value.refresh_on_create) : null
      aws_sns_topic     = directory.value.aws_sns_topic
    }
  }
}

resource "snowflake_stage_external_azure" "azure" {
  for_each = local.azure

  database                 = each.value.database
  schema                   = each.value.schema
  name                     = each.value.name
  url                      = each.value.url
  storage_integration      = each.value.storage_integration
  use_privatelink_endpoint = each.value.use_privatelink_endpoint != null ? tostring(each.value.use_privatelink_endpoint) : null
  comment                  = each.value.comment

  dynamic "file_format" {
    for_each = each.value.file_format != null ? [each.value.file_format] : []

    content {
      format_name = file_format.value.format_name
    }
  }

  dynamic "directory" {
    for_each = each.value.directory != null ? [each.value.directory] : []

    content {
      enable                   = directory.value.enable
      auto_refresh             = directory.value.auto_refresh != null ? tostring(directory.value.auto_refresh) : null
      refresh_on_create        = directory.value.refresh_on_create != null ? tostring(directory.value.refresh_on_create) : null
      notification_integration = directory.value.notification_integration
    }
  }
}

resource "snowflake_stage_external_gcs" "gcs" {
  for_each = local.gcs

  database            = each.value.database
  schema              = each.value.schema
  name                = each.value.name
  url                 = each.value.url
  storage_integration = each.value.storage_integration
  comment             = each.value.comment

  dynamic "file_format" {
    for_each = each.value.file_format != null ? [each.value.file_format] : []

    content {
      format_name = file_format.value.format_name
    }
  }

  dynamic "directory" {
    for_each = each.value.directory != null ? [each.value.directory] : []

    content {
      enable                   = directory.value.enable
      auto_refresh             = directory.value.auto_refresh != null ? tostring(directory.value.auto_refresh) : null
      refresh_on_create        = directory.value.refresh_on_create != null ? tostring(directory.value.refresh_on_create) : null
      notification_integration = directory.value.notification_integration
    }
  }
}
