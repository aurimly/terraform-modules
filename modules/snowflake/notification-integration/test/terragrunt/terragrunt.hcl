terraform {
  source = "../../"
}

# Example inputs (commented). To validate against Snowflake, replace the inputs
# below with real values (needs a Snowflake account; the provider config lives
# at the consumer unit level, e.g. SNOWFLAKE_* env vars or ~/.snowflake/config).
# Both resources are provider preview features: enable
# snowflake_notification_integration_inbound_azure_storage_queue_resource and
# snowflake_notification_integration_inbound_gcp_pubsub_resource in the
# provider block. terragrunt validate with the placeholder inputs needs no
# Snowflake connection — nothing here calls the API.
#
# inputs = {
#   integrations = {
#     "landing_azure" = {
#       name                            = "INT_LANDING_AZURE"
#       provider                        = "AZURE"
#       azure_storage_queue_primary_uri = "https://acmequeue.queue.core.windows.net/landing"
#       azure_tenant_id                 = "00000000-0000-0000-0000-000000000000"
#     }
#     "landing_gcp" = {
#       name                         = "INT_LANDING_GCP"
#       provider                     = "GCP"
#       gcp_pubsub_subscription_name = "projects/acme-data/subscriptions/snowflake-landing"
#     }
#   }
# }

inputs = {
  integrations = {
    "example_azure" = {
      name                            = "INT_EXAMPLE_AZURE"
      provider                        = "AZURE"
      azure_storage_queue_primary_uri = "https://examplequeue.queue.core.windows.net/landing"
      azure_tenant_id                 = "00000000-0000-0000-0000-000000000000"
    }
    "example_gcp" = {
      name                         = "INT_EXAMPLE_GCP"
      provider                     = "GCP"
      gcp_pubsub_subscription_name = "projects/example-project/subscriptions/snowflake-landing"
    }
  }
}
