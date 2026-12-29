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
#   row_access_policies = {
#     "region_scope" = {
#       database = "DB_ANALYTICS"
#       schema   = "GOVERNANCE"
#       name     = "RAP_REGION_SCOPE"
#       argument = [{ name = "REGION", type = "VARCHAR" }]
#       body     = "case when current_role() in ('ROLE_GLOBAL_READER') then true else REGION = current_region() end"
#     }
#   }
# }

inputs = {
  row_access_policies = {
    "example" = {
      database = "DB_EXAMPLE"
      schema   = "GOVERNANCE"
      name     = "RAP_EXAMPLE_REGION"
      argument = [
        { name = "REGION", type = "VARCHAR" },
      ]
      body = "case when current_role() in ('ROLE_GLOBAL_READER') then true else REGION = current_region() end"
    }
  }
}
