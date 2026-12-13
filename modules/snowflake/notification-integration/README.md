# snowflake/notification-integration

Map-keyed module for Snowflake inbound notification integrations. Each entry
creates one typed resource selected by `provider`:
`snowflake_notification_integration_inbound_azure_storage_queue` (Azure Event
Grid → Storage Queue) or `snowflake_notification_integration_inbound_gcp_pubsub`
(GCP Pub/Sub). Outbound notification integrations and the generic
`snowflake_notification_integration` resource are not wrapped.

**Provider preview feature** — both resources are preview. Add
`snowflake_notification_integration_inbound_azure_storage_queue_resource` and/or
`snowflake_notification_integration_inbound_gcp_pubsub_resource` to
`preview_features_enabled` in the consumer's `snowflake` provider block, or the
resources are unknown to Terraform. Preview resources can change without a
provider major bump.

Requires the `snowflake` provider (`snowflakedb/snowflake`, Terraform-only —
OpenTofu is not tested against it) version 2.25.0 or newer (the typed inbound
notification resources land in that release); configure it at the consumer unit
level.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `integrations` | `map(object)` | `{}` | Map of notification integrations keyed by an arbitrary unique ID. |

Plan-time validation: `provider` matches its enum (case-insensitive), `name`
contains none of the characters the provider excludes on identifiers (`"`, `|`,
`.`), AZURE entries set both queue URI and tenant ID, GCP entries set the
subscription path, provider-specific fields stay on their provider (including
`use_privatelink_endpoint`, which GCP does not support), the queue URI and
subscription path match their documented formats, and names are unique across
entries case-insensitively.

### `integrations` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Integration identifier; unique across the account. Changing it recreates the integration (Snowflake does not rename them). |
| `provider` | `string` | — | `AZURE` or `GCP` (case-insensitive). Selects the resource, direction and provider fields the provider sets. |
| `enabled` | `bool` | `true` | Enable the integration. Disabling suspends every integration between Snowflake and the third-party service that uses it. |
| `azure_storage_queue_primary_uri` | `string` | `null` | Queue receiving Event Grid notifications: `https://<account>.queue.core.windows.net/<queue>`. AZURE only; changing it recreates the integration. |
| `azure_tenant_id` | `string` | `null` | Azure Active Directory tenant used to generate the consent URL. AZURE only; updated in place. |
| `gcp_pubsub_subscription_name` | `string` | `null` | Pub/Sub subscription Snowflake reads from: `projects/<project>/subscriptions/<subscription>`. GCP only; one integration supports one subscription, and changing it recreates the integration. |
| `use_privatelink_endpoint` | `bool` | `null` | Use private connectivity to the queue. Unset ⇒ Snowflake default. AZURE only; changing it recreates the integration. |
| `comment` | `string` | `null` | Free-form description. Removing it on a queue integration sets an empty string — Snowflake ignores `UNSET COMMENT` there. |

## Outputs

| Name | Description |
|---|---|
| `notification_integration_names` | Map of key => plain integration name. Pass to `snowflake/stage`'s `directory.notification_integration` and `snowflake/pipe`'s `integration` attributes. |
| `notification_integration_fully_qualified_names` | Map of key => fully qualified name (quoted form). Use in grants and other SQL contexts. |
| `notification_integration_ids` | Map of key => Terraform provider ID (quoted name, used for imports). |
| `notification_integration_azure_consent` | Map of Azure key => `{ consent_url, multi_tenant_app_name }`. Complete the consent flow, then assign the application the queue data-plane role and create the Event Grid subscription; read after apply. |
| `notification_integration_gcp_service_accounts` | Map of GCP key => Snowflake service account to grant subscription access (`pubsub.subscriptions.consume`); read after apply. |

## Example

```hcl
integrations = {
  "landing_azure" = {
    name                            = "INT_LANDING_AZURE"
    provider                        = "AZURE"
    azure_storage_queue_primary_uri = "https://acmequeue.queue.core.windows.net/landing"
    azure_tenant_id                 = "00000000-0000-0000-0000-000000000000"
  }
  "landing_gcp" = {
    name                         = "INT_LANDING_GCP"
    provider                     = "GCP"
    gcp_pubsub_subscription_name = "projects/acme-data/subscriptions/snowflake-landing"
  }
}
```

## Notes

- The role running Terraform needs CREATE INTEGRATION on the account.
- Azure: complete the consent flow, assign the Snowflake multi-tenant
  application the queue data-plane role (e.g. Storage Queue Data Contributor)
  on the storage queue, and create the Event Grid subscription for that queue.
  Consent and role assignment are separate steps — consent alone does not grant
  queue access.
- GCP: grant the service account `roles/pubsub.subscriber` (or
  `pubsub.subscriptions.consume`) on the subscription. The subscription keeps a
  single integration — Snowflake reads each message once.
- These integrations carry notification direction and provider as read-only
  attributes; the module sets neither. An integration replaced outside
  Terraform with one of another type, direction or provider is recreated.
- The provider treats `use_privatelink_endpoint` as a tri-state string; the
  module exposes `bool` and converts. Leaving it unset keeps the Snowflake
  default.
- The stage module wires these into directory-table auto-refresh:
  `directory.notification_integration`.

## Import

The ID is the quoted integration name:

```shell
terraform import 'snowflake_notification_integration_inbound_azure_storage_queue.azure["landing_azure"]' '"INT_LANDING_AZURE"'
terraform import 'snowflake_notification_integration_inbound_gcp_pubsub.gcp["landing_gcp"]' '"INT_LANDING_GCP"'
```
