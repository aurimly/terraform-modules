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
#   integrations = {
#     "raw_s3" = {
#       name                      = "INT_RAW_S3"
#       provider                  = "S3"
#       storage_allowed_locations = ["s3://acme-raw/landing/"]
#       storage_aws_role_arn      = "arn:aws:iam::123456789012:role/snowflake-storage"
#     }
#     "raw_azure" = {
#       name                      = "INT_RAW_AZURE"
#       provider                  = "AZURE"
#       storage_allowed_locations = ["azure://acme.blob.core.windows.net/raw/"]
#       azure_tenant_id           = "00000000-0000-0000-0000-000000000000"
#     }
#   }
# }

inputs = {
  integrations = {
    "example_s3" = {
      name                      = "INT_EXAMPLE_S3"
      provider                  = "S3"
      storage_allowed_locations = ["s3://example-bucket/landing/"]
      storage_aws_role_arn      = "arn:aws:iam::123456789012:role/example-snowflake-storage"
      comment                   = "Example S3 storage integration"
    }
    "example_gcs" = {
      name                      = "INT_EXAMPLE_GCS"
      provider                  = "GCS"
      storage_allowed_locations = ["gcs://example-bucket/landing/"]
    }
  }
}
