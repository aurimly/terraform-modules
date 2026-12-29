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
#   authentication_policies = {
#     "strict_sso" = {
#       database               = "DB_SECURITY"
#       schema                 = "GOVERNANCE"
#       name                   = "AUTH_POLICY_SSO"
#       authentication_methods = ["SAML", "OAUTH"]
#       mfa_enrollment         = "REQUIRED"
#       client_types           = ["SNOWFLAKE_UI", "DRIVERS"]
#     }
#   }
#   account_attachments = {
#     "account_wide" = { authentication_policy_key = "strict_sso", scope = "ACCOUNT" }
#   }
# }

inputs = {
  authentication_policies = {
    "example" = {
      database               = "DB_EXAMPLE"
      schema                 = "GOVERNANCE"
      name                   = "AUTH_POLICY_EXAMPLE"
      authentication_methods = ["SAML", "OAUTH"]
      mfa_enrollment         = "OPTIONAL"
      client_types           = ["SNOWFLAKE_UI", "DRIVERS"]
    }
  }
  account_attachments = {
    "example_account" = {
      authentication_policy_key = "example"
      scope                     = "ACCOUNT"
    }
  }
}
