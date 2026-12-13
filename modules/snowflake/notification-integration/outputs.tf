output "notification_integration_names" {
  description = "Map of integration key => plain integration name. Pass to snowflake/stage's directory.notification_integration and snowflake/pipe's integration attributes."
  value = merge(
    { for k, r in snowflake_notification_integration_inbound_azure_storage_queue.azure : k => r.name },
    { for k, r in snowflake_notification_integration_inbound_gcp_pubsub.gcp : k => r.name },
  )
}

output "notification_integration_fully_qualified_names" {
  description = "Map of integration key => fully qualified name (quoted form). Use in grants and other SQL contexts."
  value = merge(
    { for k, r in snowflake_notification_integration_inbound_azure_storage_queue.azure : k => r.fully_qualified_name },
    { for k, r in snowflake_notification_integration_inbound_gcp_pubsub.gcp : k => r.fully_qualified_name },
  )
}

output "notification_integration_ids" {
  description = "Map of integration key => Terraform provider ID (quoted name, used for imports)."
  value = merge(
    { for k, r in snowflake_notification_integration_inbound_azure_storage_queue.azure : k => r.id },
    { for k, r in snowflake_notification_integration_inbound_gcp_pubsub.gcp : k => r.id },
  )
}

output "notification_integration_azure_consent" {
  description = "Map of Azure integration key => the consent URL and multi-tenant application name Snowflake generated. Complete the consent flow, then assign that application the queue data-plane role (e.g. Storage Queue Data Contributor) and create the Event Grid subscription — consent alone does not grant queue access; read after apply."
  value = {
    for k, r in snowflake_notification_integration_inbound_azure_storage_queue.azure : k => {
      consent_url           = try(r.describe_output[0].azure_consent_url, null)
      multi_tenant_app_name = try(r.describe_output[0].azure_multi_tenant_app_name, null)
    }
  }
}

output "notification_integration_gcp_service_accounts" {
  description = "Map of GCP integration key => the Snowflake service account to grant subscription access; read after apply."
  value = {
    for k, r in snowflake_notification_integration_inbound_gcp_pubsub.gcp : k => try(r.describe_output[0].gcp_pubsub_service_account, null)
  }
}
