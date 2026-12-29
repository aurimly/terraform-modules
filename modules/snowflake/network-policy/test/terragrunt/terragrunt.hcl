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
#   network_policies = {
#     "corp_only" = {
#       name            = "POLICY_CORP_ONLY"
#       allowed_ip_list = ["203.0.113.0/24"]
#       comment         = "Office ingress"
#     }
#   }
# }

inputs = {
  network_policies = {
    "example" = {
      name            = "POLICY_EXAMPLE"
      allowed_ip_list = ["203.0.113.0/24"]
      comment         = "Example network policy"
    }
  }
}
