terraform {
  required_providers {
    snowflake = {
      source  = "snowflakedb/snowflake"
      version = ">= 2.21.0"
    }
  }
}

locals {
  csv     = { for k, f in var.file_formats : k => f if upper(f.type) == "CSV" }
  json    = { for k, f in var.file_formats : k => f if upper(f.type) == "JSON" }
  parquet = { for k, f in var.file_formats : k => f if upper(f.type) == "PARQUET" }
  avro    = { for k, f in var.file_formats : k => f if upper(f.type) == "AVRO" }
  orc     = { for k, f in var.file_formats : k => f if upper(f.type) == "ORC" }
  xml     = { for k, f in var.file_formats : k => f if upper(f.type) == "XML" }
}

resource "snowflake_file_format_csv" "csv" {
  for_each = local.csv

  database = each.value.database
  schema   = each.value.schema
  name     = each.value.name
  comment  = each.value.comment

  binary_format                  = each.value.csv.binary_format
  compression                    = each.value.csv.compression
  date_format                    = each.value.csv.date_format
  empty_field_as_null            = each.value.csv.empty_field_as_null != null ? tostring(each.value.csv.empty_field_as_null) : null
  encoding                       = each.value.csv.encoding
  error_on_column_count_mismatch = each.value.csv.error_on_column_count_mismatch != null ? tostring(each.value.csv.error_on_column_count_mismatch) : null
  escape                         = each.value.csv.escape
  escape_unenclosed_field        = each.value.csv.escape_unenclosed_field
  field_delimiter                = each.value.csv.field_delimiter
  field_optionally_enclosed_by   = each.value.csv.field_optionally_enclosed_by
  file_extension                 = each.value.csv.file_extension
  multi_line                     = each.value.csv.multi_line != null ? tostring(each.value.csv.multi_line) : null
  null_if                        = each.value.csv.null_if
  parse_header                   = each.value.csv.parse_header != null ? tostring(each.value.csv.parse_header) : null
  record_delimiter               = each.value.csv.record_delimiter
  replace_invalid_characters     = each.value.csv.replace_invalid_characters != null ? tostring(each.value.csv.replace_invalid_characters) : null
  skip_blank_lines               = each.value.csv.skip_blank_lines != null ? tostring(each.value.csv.skip_blank_lines) : null
  skip_byte_order_mark           = each.value.csv.skip_byte_order_mark != null ? tostring(each.value.csv.skip_byte_order_mark) : null
  skip_header                    = each.value.csv.skip_header
  time_format                    = each.value.csv.time_format
  timestamp_format               = each.value.csv.timestamp_format
  trim_space                     = each.value.csv.trim_space != null ? tostring(each.value.csv.trim_space) : null
}

resource "snowflake_file_format_json" "json" {
  for_each = local.json

  database = each.value.database
  schema   = each.value.schema
  name     = each.value.name
  comment  = each.value.comment

  allow_duplicate            = each.value.json.allow_duplicate != null ? tostring(each.value.json.allow_duplicate) : null
  binary_format              = each.value.json.binary_format
  compression                = each.value.json.compression
  date_format                = each.value.json.date_format
  enable_octal               = each.value.json.enable_octal != null ? tostring(each.value.json.enable_octal) : null
  file_extension             = each.value.json.file_extension
  ignore_utf8_errors         = each.value.json.ignore_utf8_errors != null ? tostring(each.value.json.ignore_utf8_errors) : null
  multi_line                 = each.value.json.multi_line != null ? tostring(each.value.json.multi_line) : null
  null_if                    = each.value.json.null_if
  replace_invalid_characters = each.value.json.replace_invalid_characters != null ? tostring(each.value.json.replace_invalid_characters) : null
  skip_byte_order_mark       = each.value.json.skip_byte_order_mark != null ? tostring(each.value.json.skip_byte_order_mark) : null
  strip_null_values          = each.value.json.strip_null_values != null ? tostring(each.value.json.strip_null_values) : null
  strip_outer_array          = each.value.json.strip_outer_array != null ? tostring(each.value.json.strip_outer_array) : null
  time_format                = each.value.json.time_format
  timestamp_format           = each.value.json.timestamp_format
  trim_space                 = each.value.json.trim_space != null ? tostring(each.value.json.trim_space) : null
}

resource "snowflake_file_format_parquet" "parquet" {
  for_each = local.parquet

  database = each.value.database
  schema   = each.value.schema
  name     = each.value.name
  comment  = each.value.comment

  binary_as_text             = each.value.parquet.binary_as_text != null ? tostring(each.value.parquet.binary_as_text) : null
  compression                = each.value.parquet.compression
  null_if                    = each.value.parquet.null_if
  replace_invalid_characters = each.value.parquet.replace_invalid_characters != null ? tostring(each.value.parquet.replace_invalid_characters) : null
  trim_space                 = each.value.parquet.trim_space != null ? tostring(each.value.parquet.trim_space) : null
  use_logical_type           = each.value.parquet.use_logical_type != null ? tostring(each.value.parquet.use_logical_type) : null
  use_vectorized_scanner     = each.value.parquet.use_vectorized_scanner != null ? tostring(each.value.parquet.use_vectorized_scanner) : null
}

resource "snowflake_file_format_avro" "avro" {
  for_each = local.avro

  database = each.value.database
  schema   = each.value.schema
  name     = each.value.name
  comment  = each.value.comment

  compression                = each.value.avro.compression
  null_if                    = each.value.avro.null_if
  replace_invalid_characters = each.value.avro.replace_invalid_characters != null ? tostring(each.value.avro.replace_invalid_characters) : null
  trim_space                 = each.value.avro.trim_space != null ? tostring(each.value.avro.trim_space) : null
}

resource "snowflake_file_format_orc" "orc" {
  for_each = local.orc

  database = each.value.database
  schema   = each.value.schema
  name     = each.value.name
  comment  = each.value.comment

  null_if                    = each.value.orc.null_if
  replace_invalid_characters = each.value.orc.replace_invalid_characters != null ? tostring(each.value.orc.replace_invalid_characters) : null
  trim_space                 = each.value.orc.trim_space != null ? tostring(each.value.orc.trim_space) : null
}

resource "snowflake_file_format_xml" "xml" {
  for_each = local.xml

  database = each.value.database
  schema   = each.value.schema
  name     = each.value.name
  comment  = each.value.comment

  compression                = each.value.xml.compression
  disable_auto_convert       = each.value.xml.disable_auto_convert != null ? tostring(each.value.xml.disable_auto_convert) : null
  ignore_utf8_errors         = each.value.xml.ignore_utf8_errors != null ? tostring(each.value.xml.ignore_utf8_errors) : null
  preserve_space             = each.value.xml.preserve_space != null ? tostring(each.value.xml.preserve_space) : null
  replace_invalid_characters = each.value.xml.replace_invalid_characters != null ? tostring(each.value.xml.replace_invalid_characters) : null
  skip_byte_order_mark       = each.value.xml.skip_byte_order_mark != null ? tostring(each.value.xml.skip_byte_order_mark) : null
  strip_outer_element        = each.value.xml.strip_outer_element != null ? tostring(each.value.xml.strip_outer_element) : null
}
