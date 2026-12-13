# snowflake/storage-integration

Map-keyed module for Snowflake storage integrations. Each entry creates one
typed resource selected by `provider`: `snowflake_storage_integration_aws`
(`S3`, `S3GOV`, `S3CHINA`), `snowflake_storage_integration_azure`, or
`snowflake_storage_integration_gcs`. The generic `snowflake_storage_integration`
resource is deprecated since provider v2.13 and is not wrapped here.

Requires the `snowflake` provider (`snowflakedb/snowflake`, Terraform-only —
OpenTofu is not tested against it) version 2.18.0 or newer: the typed resources
are preview until 2.17.0 and stable from 2.18.0 (and `storage_aws_external_id`
is settable from 2.15.0); configure the provider at the consumer unit level.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `integrations` | `map(object)` | `{}` | Map of storage integrations keyed by an arbitrary unique ID. |

Plan-time validation: `provider` matches its enum (case-insensitive), `name`
contains none of the characters the provider excludes on identifiers (`"`, `|`,
`.`), `storage_allowed_locations` is non-empty, S3/S3GOV/S3CHINA entries set
`storage_aws_role_arn`, AZURE entries set `azure_tenant_id`, AWS-specific
attributes appear only on AWS entries and `azure_tenant_id` only on AZURE,
`use_privatelink_endpoint` appears only on AWS and AZURE entries, every allowed
and blocked location uses the provider's scheme (`s3://` for `S3`, `s3gov://`
for `S3GOV`, `s3china://` for `S3CHINA`, `azure://`, `gcs://`), and names are
unique across entries case-insensitively.

### `integrations` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Integration identifier; unique across the account. |
| `provider` | `string` | — | `S3`, `S3GOV`, `S3CHINA`, `AZURE`, or `GCS` (case-insensitive). Selects the resource and, for AWS, the provider's `storage_provider`. |
| `enabled` | `bool` | `true` | Allow stages to reference the integration. Disabling blocks new stages and cuts storage access for existing ones. |
| `storage_allowed_locations` | `list(string)` | — | Locations external stages may reference. Scheme depends on the AWS partition: `s3://` for `S3`, `s3gov://` for `S3GOV`, `s3china://` for `S3CHINA`; `azure://` and `gcs://` otherwise. Sent as a set — order is irrelevant. |
| `storage_blocked_locations` | `list(string)` | `null` | Locations external stages may not reference. Sent as a set. |
| `storage_aws_role_arn` | `string` | `null` | AWS IAM role granting bucket access. Required for `S3`/`S3GOV`/`S3CHINA`; rejected elsewhere. |
| `storage_aws_external_id` | `string` | `null` | External ID in the role's trust relationship. When unset, Snowflake generates one — read it from `storage_integration_aws_iam` after apply. AWS only. |
| `storage_aws_object_acl` | `string` | `null` | `bucket-owner-full-control` is the only supported value. AWS only. |
| `azure_tenant_id` | `string` | `null` | Office 365 tenant owning the allowed and blocked storage accounts. Required for `AZURE`; rejected elsewhere. |
| `use_privatelink_endpoint` | `bool` | `null` | Use outbound private connectivity. Unset ⇒ Snowflake default. AWS and AZURE only (the provider has no GCS setting). |
| `comment` | `string` | `null` | Free-form description shown in `SHOW STORAGE INTEGRATIONS`. |

## Outputs

| Name | Description |
|---|---|
| `storage_integration_fully_qualified_names` | Map of key => fully qualified name (quoted form). Use in grants and other SQL contexts. |
| `storage_integration_names` | Map of key => plain integration name. Pass to `snowflake/stage`'s `storage_integration` attribute. |
| `storage_integration_ids` | Map of key => Terraform provider ID (quoted name, used for imports). |
| `storage_integration_aws_iam` | Map of AWS key => `{ iam_user_arn, external_id }` from `DESCRIBE STORAGE INTEGRATION`. Put both into the IAM role trust policy; read after apply. |
| `storage_integration_azure_consent` | Map of Azure key => `{ consent_url, multi_tenant_app_name }`. Complete the consent flow, then grant that application the data-plane role (e.g. Storage Blob Data Reader) on the container; read after apply. |
| `storage_integration_gcs_service_accounts` | Map of GCS key => Snowflake service account to grant object access on the bucket; read after apply. |

## Example

```hcl
integrations = {
  "raw_s3" = {
    name                      = "INT_RAW_S3"
    provider                  = "S3"
    storage_allowed_locations = ["s3://acme-raw/landing/"]
    storage_aws_role_arn      = "arn:aws:iam::123456789012:role/snowflake-storage"
  }
  "raw_azure" = {
    name                      = "INT_RAW_AZURE"
    provider                  = "AZURE"
    storage_allowed_locations = ["azure://acme.blob.core.windows.net/raw/"]
    azure_tenant_id           = "00000000-0000-0000-0000-000000000000"
  }
  "raw_gcs" = {
    name                      = "INT_RAW_GCS"
    provider                  = "GCS"
    storage_allowed_locations = ["gcs://acme-raw/landing/"]
  }
}
```

## Notes

- AWS: create the IAM role trust policy from `storage_integration_aws_iam`
  (`iam_user_arn` as the principal, `external_id` as the condition). Until the
  trust policy exists, stages that use the integration fail at creation.
- Azure: complete the consent flow at `consent_url`, then assign the
  `multi_tenant_app_name` application the data-plane role on the storage
  account/container (e.g. Storage Blob Data Reader for reads). Consent alone
  creates the service principal — it does not grant blob access. Azure tenant
  IDs are GUIDs; the module does not reformat them.
- GCS: grant the `storage_integration_gcs_service_accounts` account object
  access on the bucket.
- The role running Terraform needs CREATE INTEGRATION on the account.
- Storage locations are sets in the provider, so reordering the list causes no
  diff; duplicates collapse.
- `use_privatelink_endpoint` becomes the provider's `"true"`/`"false"` string;
  leaving it unset keeps the provider's `"default"` sentinel, which means the
  Snowflake default.
- Stages are separate: `snowflake/stage` takes the integration name through its
  `storage_integration` attribute.

## Import

Each typed resource has its own import address. The ID is the quoted
integration name:

```shell
terraform import 'snowflake_storage_integration_aws.aws["raw_s3"]' '"INT_RAW_S3"'
terraform import 'snowflake_storage_integration_azure.azure["raw_azure"]' '"INT_RAW_AZURE"'
terraform import 'snowflake_storage_integration_gcs.gcs["raw_gcs"]' '"INT_RAW_GCS"'
```
