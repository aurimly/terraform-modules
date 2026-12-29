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
#   security_integrations = {
#     "sso_okta" = {
#       name = "INT_SSO_OKTA"
#       type = "SAML2"
#       saml2 = {
#         provider  = "OKTA"
#         issuer    = "http://www.okta.com/exkexample"
#         sso_url   = "https://example.okta.com/app/example/sso/saml"
#         x509_cert = "MIID...single-line-base64..."
#       }
#     }
#     "scim_okta" = {
#       name    = "INT_SCIM_OKTA"
#       type    = "SCIM"
#       enabled = true
#       scim = {
#         client      = "OKTA"
#         run_as_role = "OKTA_PROVISIONER"
#       }
#     }
#   }
# }

inputs = {
  security_integrations = {
    "example_saml" = {
      name = "INT_EXAMPLE_SAML"
      type = "SAML2"
      saml2 = {
        provider  = "CUSTOM"
        issuer    = "https://idp.example.com"
        sso_url   = "https://idp.example.com/sso"
        x509_cert = "QUJDRA=="
      }
    }
    "example_scim" = {
      name    = "INT_EXAMPLE_SCIM"
      type    = "SCIM"
      enabled = true
      scim = {
        client      = "GENERIC"
        run_as_role = "GENERIC_SCIM_PROVISIONER"
      }
    }
  }
}
