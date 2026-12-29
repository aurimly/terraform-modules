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
#   network_rules = {
#     "office" = {
#       database   = "DB_SECURITY"
#       schema     = "NETWORK"
#       name       = "RULE_OFFICE"
#       type       = "IPV4"
#       mode       = "INGRESS"
#       value_list = ["203.0.113.0/24"]
#     }
#   }
# }

inputs = {
  network_rules = {
    "example" = {
      database   = "DB_EXAMPLE"
      schema     = "NETWORK"
      name       = "RULE_EXAMPLE"
      type       = "IPV4"
      mode       = "INGRESS"
      value_list = ["203.0.113.0/24"]
      comment    = "Example network rule"
    }
  }
}
