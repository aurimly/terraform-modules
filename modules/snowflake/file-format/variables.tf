variable "file_formats" {
  description = "Map of Snowflake file formats keyed by an arbitrary identifier. Each entry creates one typed snowflake_file_format_* resource selected by type; the type-specific options live in the block matching type."
  type = map(object({
    database = string
    schema   = string
    name     = string
    type     = string
    comment  = optional(string)
    csv = optional(object({
      binary_format                  = optional(string)
      compression                    = optional(string)
      date_format                    = optional(string)
      empty_field_as_null            = optional(bool)
      encoding                       = optional(string)
      error_on_column_count_mismatch = optional(bool)
      escape                         = optional(string)
      escape_unenclosed_field        = optional(string)
      field_delimiter                = optional(string)
      field_optionally_enclosed_by   = optional(string)
      file_extension                 = optional(string)
      multi_line                     = optional(bool)
      null_if                        = optional(list(string))
      parse_header                   = optional(bool)
      record_delimiter               = optional(string)
      replace_invalid_characters     = optional(bool)
      skip_blank_lines               = optional(bool)
      skip_byte_order_mark           = optional(bool)
      skip_header                    = optional(number)
      time_format                    = optional(string)
      timestamp_format               = optional(string)
      trim_space                     = optional(bool)
    }))
    json = optional(object({
      allow_duplicate            = optional(bool)
      binary_format              = optional(string)
      compression                = optional(string)
      date_format                = optional(string)
      enable_octal               = optional(bool)
      file_extension             = optional(string)
      ignore_utf8_errors         = optional(bool)
      multi_line                 = optional(bool)
      null_if                    = optional(list(string))
      replace_invalid_characters = optional(bool)
      skip_byte_order_mark       = optional(bool)
      strip_null_values          = optional(bool)
      strip_outer_array          = optional(bool)
      time_format                = optional(string)
      timestamp_format           = optional(string)
      trim_space                 = optional(bool)
    }))
    parquet = optional(object({
      binary_as_text             = optional(bool)
      compression                = optional(string)
      null_if                    = optional(list(string))
      replace_invalid_characters = optional(bool)
      trim_space                 = optional(bool)
      use_logical_type           = optional(bool)
      use_vectorized_scanner     = optional(bool)
    }))
    avro = optional(object({
      compression                = optional(string)
      null_if                    = optional(list(string))
      replace_invalid_characters = optional(bool)
      trim_space                 = optional(bool)
    }))
    orc = optional(object({
      null_if                    = optional(list(string))
      replace_invalid_characters = optional(bool)
      trim_space                 = optional(bool)
    }))
    xml = optional(object({
      compression                = optional(string)
      disable_auto_convert       = optional(bool)
      ignore_utf8_errors         = optional(bool)
      preserve_space             = optional(bool)
      replace_invalid_characters = optional(bool)
      skip_byte_order_mark       = optional(bool)
      strip_outer_element        = optional(bool)
    }))
  }))
  default = {}

  validation {
    condition = alltrue([
      for f in var.file_formats :
      contains(["CSV", "JSON", "PARQUET", "AVRO", "ORC", "XML"], upper(f.type))
    ])
    error_message = "type must be one of CSV, JSON, PARQUET, AVRO, ORC or XML (case-insensitive)."
  }

  validation {
    condition     = alltrue([for f in var.file_formats : can(regex("^[^|.\"]+$", f.database)) && can(regex("^[^|.\"]+$", f.schema)) && can(regex("^[^|.\"]+$", f.name))])
    error_message = "database, schema and name must not contain \"|\", \" or . (provider limitation on identifiers; values with these characters don't survive apply and break imports)."
  }

  validation {
    condition = alltrue([
      for f in var.file_formats :
      length([
        for b in [f.csv != null, f.json != null, f.parquet != null, f.avro != null, f.orc != null, f.xml != null] : b if b
      ]) == 1
    ])
    error_message = "each file format must set exactly one type-specific options block: csv, json, parquet, avro, orc or xml."
  }

  validation {
    condition = alltrue([
      for f in var.file_formats :
      (upper(f.type) == "CSV" && f.csv != null) ||
      (upper(f.type) == "JSON" && f.json != null) ||
      (upper(f.type) == "PARQUET" && f.parquet != null) ||
      (upper(f.type) == "AVRO" && f.avro != null) ||
      (upper(f.type) == "ORC" && f.orc != null) ||
      (upper(f.type) == "XML" && f.xml != null)
    ])
    error_message = "the options block must match type — a CSV file format takes csv, a JSON one json, and so on."
  }

  validation {
    condition = alltrue([
      for f in var.file_formats :
      f.csv == null || f.csv.compression == null || contains(["AUTO", "GZIP", "BZ2", "BROTLI", "ZSTD", "DEFLATE", "RAW_DEFLATE", "NONE"], upper(f.csv.compression))
    ])
    error_message = "csv.compression must be one of AUTO, GZIP, BZ2, BROTLI, ZSTD, DEFLATE, RAW_DEFLATE or NONE (case-insensitive)."
  }

  validation {
    condition = alltrue([
      for f in var.file_formats :
      f.json == null || f.json.compression == null || contains(["AUTO", "GZIP", "BZ2", "BROTLI", "ZSTD", "DEFLATE", "RAW_DEFLATE", "NONE"], upper(f.json.compression))
    ])
    error_message = "json.compression must be one of AUTO, GZIP, BZ2, BROTLI, ZSTD, DEFLATE, RAW_DEFLATE or NONE (case-insensitive)."
  }

  validation {
    condition = alltrue([
      for f in var.file_formats :
      f.parquet == null || f.parquet.compression == null || contains(["AUTO", "LZO", "SNAPPY", "NONE"], upper(f.parquet.compression))
    ])
    error_message = "parquet.compression must be one of AUTO, LZO, SNAPPY or NONE (case-insensitive)."
  }

  validation {
    condition = alltrue([
      for f in var.file_formats :
      f.avro == null || f.avro.compression == null || contains(["AUTO", "GZIP", "BROTLI", "ZSTD", "DEFLATE", "RAW_DEFLATE", "NONE"], upper(f.avro.compression))
    ])
    error_message = "avro.compression must be one of AUTO, GZIP, BROTLI, ZSTD, DEFLATE, RAW_DEFLATE or NONE (case-insensitive)."
  }

  validation {
    condition = alltrue([
      for f in var.file_formats :
      f.xml == null || f.xml.compression == null || contains(["AUTO", "GZIP", "BZ2", "BROTLI", "ZSTD", "DEFLATE", "RAW_DEFLATE", "NONE"], upper(f.xml.compression))
    ])
    error_message = "xml.compression must be one of AUTO, GZIP, BZ2, BROTLI, ZSTD, DEFLATE, RAW_DEFLATE or NONE (case-insensitive)."
  }

  validation {
    condition = alltrue([
      for f in var.file_formats :
      (f.csv == null || f.csv.binary_format == null || contains(["HEX", "BASE64", "UTF8"], upper(f.csv.binary_format))) &&
      (f.json == null || f.json.binary_format == null || contains(["HEX", "BASE64", "UTF8"], upper(f.json.binary_format)))
    ])
    error_message = "binary_format must be one of HEX, BASE64 or UTF8 (case-insensitive)."
  }

  validation {
    condition = alltrue(flatten([
      for key, f in var.file_formats : [
        for other_key, n in var.file_formats :
        key == other_key || upper(f.database) != upper(n.database) || upper(f.schema) != upper(n.schema) || upper(f.name) != upper(n.name)
      ]
    ]))
    error_message = "file format names must be unique within each (database, schema), case-insensitively — two entries sharing a (database, schema, name) triple conflict at apply."
  }
}
