terraform {
  source = "../../"
}

# Example inputs (commented). To validate against Snowflake, replace the inputs
# below with real values (needs a Snowflake account; the provider config lives
# at the consumer unit level, e.g. SNOWFLAKE_* env vars or ~/.snowflake/config).
# snowflake_external_table is a provider preview feature: enable
# snowflake_external_table_resource in the provider block. terragrunt validate
# with the placeholder inputs needs no Snowflake connection — nothing here
# calls the API.
#
# inputs = {
#   external_tables = {
#     "raw_events" = {
#       database    = "DB_ANALYTICS"
#       schema      = "RAW"
#       name        = "EXT_RAW_EVENTS"
#       location    = "@DB_ANALYTICS.RAW.STAGE_LANDING"
#       file_format = "TYPE = JSON"
#       columns = [
#         { name = "ID", type = "NUMBER(38,0)", as = "value:id::number" },
#         { name = "PAYLOAD", type = "VARIANT", as = "value" },
#       ]
#     }
#   }
# }

inputs = {
  external_tables = {
    "example_events" = {
      database    = "DB_EXAMPLE"
      schema      = "SCHEMA_EXAMPLE"
      name        = "EXT_EXAMPLE_EVENTS"
      location    = "@DB_EXAMPLE.SCHEMA_EXAMPLE.STAGE_EXAMPLE"
      file_format = "TYPE = JSON"
      columns = [
        { name = "ID", type = "NUMBER(38,0)", as = "value:id::number" },
        { name = "PAYLOAD", type = "VARIANT", as = "value" },
      ]
      comment = "Example external table over the landing stage"
    }
  }
}
