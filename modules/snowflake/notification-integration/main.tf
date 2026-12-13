terraform {
  required_providers {
    snowflake = {
      source  = "snowflakedb/snowflake"
      version = ">= 2.25.0"
    }
  }
}

locals {
  azure = { for k, i in var.integrations : k => i if upper(i.provider) == "AZURE" }
  gcp   = { for k, i in var.integrations : k => i if upper(i.provider) == "GCP" }
}

resource "snowflake_notification_integration_inbound_azure_storage_queue" "azure" {
  for_each = local.azure

  name                            = each.value.name
  enabled                         = each.value.enabled
  azure_storage_queue_primary_uri = each.value.azure_storage_queue_primary_uri
  azure_tenant_id                 = each.value.azure_tenant_id
  use_privatelink_endpoint        = each.value.use_privatelink_endpoint != null ? tostring(each.value.use_privatelink_endpoint) : null
  comment                         = each.value.comment
}

resource "snowflake_notification_integration_inbound_gcp_pubsub" "gcp" {
  for_each = local.gcp

  name                         = each.value.name
  enabled                      = each.value.enabled
  gcp_pubsub_subscription_name = each.value.gcp_pubsub_subscription_name
  comment                      = each.value.comment
}
