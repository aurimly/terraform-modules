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
#   stages = {
#     "raw_files" = {
#       database  = "DB_ANALYTICS"
#       schema    = "RAW"
#       name      = "STAGE_RAW_FILES"
#       type      = "INTERNAL"
#       directory = { enable = true }
#     }
#     "landing_s3" = {
#       database            = "DB_ANALYTICS"
#       schema              = "RAW"
#       name                = "STAGE_LANDING_S3"
#       type                = "S3"
#       url                 = "s3://acme-raw/landing/"
#       storage_integration = "INT_RAW_S3"
#       file_format = {
#         format_name = "\"DB_ANALYTICS\".\"RAW\".\"FMT_EVENTS_PARQUET\""
#       }
#       directory = {
#         enable        = true
#         auto_refresh  = true
#         aws_sns_topic = "arn:aws:sns:us-east-1:123456789012:stage-landing"
#       }
#     }
#   }
# }

inputs = {
  stages = {
    "example_internal" = {
      database  = "DB_EXAMPLE"
      schema    = "SCHEMA_EXAMPLE"
      name      = "STAGE_EXAMPLE_INTERNAL"
      type      = "INTERNAL"
      directory = { enable = true }
    }
    "example_s3" = {
      database            = "DB_EXAMPLE"
      schema              = "SCHEMA_EXAMPLE"
      name                = "STAGE_EXAMPLE_S3"
      type                = "S3"
      url                 = "s3://example-bucket/landing/"
      storage_integration = "INT_EXAMPLE_S3"
      file_format = {
        format_name = "\"DB_EXAMPLE\".\"SCHEMA_EXAMPLE\".\"FMT_EXAMPLE_CSV\""
      }
      directory = {
        enable        = true
        auto_refresh  = true
        aws_sns_topic = "arn:aws:sns:us-east-1:123456789012:stage-example"
      }
    }
  }
}
