terraform {
  required_providers {
    snowflake = {
      source  = "snowflakedb/snowflake"
      version = ">= 2.5.0"
    }
  }
}

resource "snowflake_external_table" "external_table" {
  for_each = var.external_tables

  database          = each.value.database
  schema            = each.value.schema
  name              = each.value.name
  location          = each.value.location
  file_format       = each.value.file_format
  partition_by      = each.value.partition_by
  pattern           = each.value.pattern
  table_format      = each.value.table_format != null ? lower(each.value.table_format) : null
  auto_refresh      = each.value.table_format != null ? false : each.value.auto_refresh
  refresh_on_create = each.value.table_format != null ? false : each.value.refresh_on_create
  aws_sns_topic     = each.value.aws_sns_topic
  copy_grants       = each.value.copy_grants
  comment           = each.value.comment

  dynamic "column" {
    for_each = each.value.columns

    content {
      name = column.value.name
      type = column.value.type
      as   = column.value.as
    }
  }
}
