variable "integrations" {
  description = "Map of Snowflake notification integrations keyed by an arbitrary identifier. Each entry creates one typed inbound notification integration selected by provider. Provider preview feature — enable the matching preview_features_enabled flag in the consumer's provider block."
  type = map(object({
    name                            = string
    provider                        = string
    enabled                         = optional(bool, true)
    comment                         = optional(string)
    azure_storage_queue_primary_uri = optional(string)
    azure_tenant_id                 = optional(string)
    gcp_pubsub_subscription_name    = optional(string)
    use_privatelink_endpoint        = optional(bool)
  }))
  default = {}

  validation {
    condition     = alltrue([for i in var.integrations : contains(["AZURE", "GCP"], upper(i.provider))])
    error_message = "provider must be AZURE (inbound Azure Storage Queue) or GCP (inbound Google Cloud Pub/Sub), case-insensitive."
  }

  validation {
    condition     = alltrue([for i in var.integrations : can(regex("^[^|.\"]+$", i.name))])
    error_message = "name must not contain \"|\", \" or . (provider limitation on integration identifiers; values with these characters don't survive apply and break imports)."
  }

  validation {
    condition = alltrue([
      for i in var.integrations :
      upper(i.provider) != "AZURE" || (i.azure_storage_queue_primary_uri != null && i.azure_tenant_id != null)
    ])
    error_message = "AZURE integrations require azure_storage_queue_primary_uri and azure_tenant_id."
  }

  validation {
    condition = alltrue([
      for i in var.integrations :
      upper(i.provider) != "GCP" || i.gcp_pubsub_subscription_name != null
    ])
    error_message = "GCP integrations require gcp_pubsub_subscription_name."
  }

  validation {
    condition = alltrue([
      for i in var.integrations :
      !(upper(i.provider) == "AZURE" && i.gcp_pubsub_subscription_name != null) &&
      !(upper(i.provider) == "GCP" && (i.azure_storage_queue_primary_uri != null || i.azure_tenant_id != null || i.use_privatelink_endpoint != null))
    ])
    error_message = "Azure queue fields belong to AZURE integrations only; gcp_pubsub_subscription_name and the absence of Azure fields belong to GCP integrations (the provider has no Pub/Sub private-link setting)."
  }

  validation {
    condition = alltrue([
      for i in var.integrations :
      i.azure_storage_queue_primary_uri == null || can(regex("^https://[[:alnum:]]+\\.queue\\.core\\.windows\\.net/[^/]+$", i.azure_storage_queue_primary_uri))
    ])
    error_message = "azure_storage_queue_primary_uri must be an Azure Queue Storage URL of the form https://<account>.queue.core.windows.net/<queue>."
  }

  validation {
    condition = alltrue([
      for i in var.integrations :
      i.gcp_pubsub_subscription_name == null || can(regex("^projects/[^/]+/subscriptions/[^/]+$", i.gcp_pubsub_subscription_name))
    ])
    error_message = "gcp_pubsub_subscription_name must be the full subscription path projects/<project>/subscriptions/<subscription>."
  }

  validation {
    condition = alltrue(flatten([
      for key, i in var.integrations : [
        for other_key, n in var.integrations :
        key == other_key || upper(i.name) != upper(n.name)
      ]
    ]))
    error_message = "notification integration names must be unique across the account, case-insensitively — two entries sharing a name conflict at apply."
  }
}
