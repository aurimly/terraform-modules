terraform {
  source = "../../"
}

# Example inputs (commented). To validate against Snowflake, replace the inputs
# below with real values (needs a Snowflake account; the provider config lives
# at the consumer unit level, e.g. SNOWFLAKE_* env vars or ~/.snowflake/config).
# snowflake_account_password_policy_attachment and
# snowflake_user_password_policy_attachment are provider preview features:
# enable snowflake_account_password_policy_attachment_resource and
# snowflake_user_password_policy_attachment_resource in the provider block.
# terragrunt validate with the placeholder inputs needs no Snowflake
# connection — nothing here calls the API.
#
# inputs = {
#   password_policies = {
#     "corp" = {
#       database = "DB_SECURITY"
#       schema   = "GOVERNANCE"
#       name     = "PASSWORD_POLICY_CORP"
#       min_length = 12
#     }
#   }
#   account_attachments = { "account" = { password_policy_key = "corp" } }
# }

inputs = {
  password_policies = {
    "example" = {
      database          = "DB_EXAMPLE"
      schema            = "GOVERNANCE"
      name              = "PASSWORD_POLICY_EXAMPLE"
      min_length        = 12
      max_length        = 64
      max_retries       = 5
      lockout_time_mins = 15
      history           = 5
    }
  }
  account_attachments = {
    "example_account" = {
      password_policy_key = "example"
    }
  }
}
