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
#   masking_policies = {
#     "pii_email" = {
#       database    = "DB_ANALYTICS"
#       schema      = "GOVERNANCE"
#       name        = "MASK_PII_EMAIL"
#       argument    = [{ name = "EMAIL", type = "VARCHAR" }]
#       body        = "case when current_role() in ('ROLE_PII_READER') then EMAIL else '***@***.***' end"
#       return_data_type = "VARCHAR"
#     }
#   }
# }

inputs = {
  masking_policies = {
    "example" = {
      database = "DB_EXAMPLE"
      schema   = "GOVERNANCE"
      name     = "MASK_EXAMPLE_EMAIL"
      argument = [
        { name = "EMAIL", type = "VARCHAR" },
      ]
      body             = "case when current_role() in ('ROLE_PII_READER') then EMAIL else '***@***.***' end"
      return_data_type = "VARCHAR"
    }
  }
}
