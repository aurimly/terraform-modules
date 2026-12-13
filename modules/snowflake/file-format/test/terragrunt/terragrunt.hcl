terraform {
  source = "../../"
}

# Example inputs (commented). To validate against Snowflake, replace the inputs
# below with real values (needs a Snowflake account; the provider config lives
# at the consumer unit level, e.g. SNOWFLAKE_* env vars or ~/.snowflake/config).
# terragrunt validate with the placeholder inputs needs no Snowflake
# connection — nothing here calls the API.
#
# inputs = {
#   file_formats = {
#     "events_csv" = {
#       database = "DB_ANALYTICS"
#       schema   = "RAW"
#       name     = "FMT_EVENTS_CSV"
#       type     = "CSV"
#       csv = {
#         compression         = "GZIP"
#         field_delimiter     = "|"
#         skip_header         = 1
#         empty_field_as_null = true
#         trim_space          = true
#       }
#     }
#     "telemetry_parquet" = {
#       database = "DB_ANALYTICS"
#       schema   = "RAW"
#       name     = "FMT_TELEMETRY_PARQUET"
#       type     = "PARQUET"
#       parquet = {
#         compression = "SNAPPY"
#       }
#     }
#   }
# }

inputs = {
  file_formats = {
    "example_csv" = {
      database = "DB_EXAMPLE"
      schema   = "SCHEMA_EXAMPLE"
      name     = "FMT_EXAMPLE_CSV"
      type     = "CSV"
      csv = {
        compression         = "GZIP"
        field_delimiter     = "|"
        skip_header         = 1
        empty_field_as_null = true
      }
    }
    "example_json" = {
      database = "DB_EXAMPLE"
      schema   = "SCHEMA_EXAMPLE"
      name     = "FMT_EXAMPLE_JSON"
      type     = "JSON"
      json = {
        strip_outer_array = true
      }
    }
  }
}
