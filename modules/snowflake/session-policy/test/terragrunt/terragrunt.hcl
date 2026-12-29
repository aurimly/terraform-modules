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
#   session_policies = {
#     "short_idle" = {
#       database                     = "DB_SECURITY"
#       schema                       = "GOVERNANCE"
#       name                         = "SESSION_POLICY_SHORT"
#       session_idle_timeout_mins    = 30
#       session_ui_idle_timeout_mins = 60
#       allowed_secondary_roles = { roles = ["ANALYST"] }
#     }
#   }
#   account_attachments = { "account_wide" = { session_policy_key = "short_idle", scope = "ACCOUNT" } }
# }

inputs = {
  session_policies = {
    "example" = {
      database                     = "DB_EXAMPLE"
      schema                       = "GOVERNANCE"
      name                         = "SESSION_POLICY_EXAMPLE"
      session_idle_timeout_mins    = 30
      session_ui_idle_timeout_mins = 60
      allowed_secondary_roles = {
        roles = ["ANALYST"]
      }
    }
  }
  account_attachments = {
    "example_account" = {
      session_policy_key = "example"
      scope              = "ACCOUNT"
    }
  }
}
