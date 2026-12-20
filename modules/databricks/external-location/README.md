# databricks/external-location

Map-keyed module for Unity Catalog external locations
(`databricks_external_location`). Each entry in `external_locations` combines a
cloud storage URL with a storage credential, optional SSE encryption details
and an optional managed file-events queue.

Requires the `databricks` provider (`databricks/databricks`) version 1.148.0 or
newer: file events support landed in 1.82.0, creating with an explicit
`enable_file_events = false` first sent the field in 1.117.0, and 1.148.0 fixed
the update path that disables file events when the workspace enables them by
default. This resource works with a **workspace-level provider only**.

## Destroy semantics

- Removing an external location entry deletes it. With
  `force_destroy = false` (default) the API refuses while dependent tables,
  volumes or other objects use the location; `force_destroy = true` deletes it.
- `force_update = false` (default) makes the API refuse updates while
  dependents exist.
- Changing `name` forces creation of a new resource. `url`,
  `credential_name` and the other fields update in place.
- Disabling managed file events tears down managed queue resources
  asynchronously; the provider drops the queue from the update request.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `external_locations` | `map(object)` | `{}` | External locations keyed by an arbitrary unique ID. |

Plan-time validation: map keys are non-empty; `name`, `url` and
`credential_name` are non-empty; names are unique case-insensitively;
`owner` and `metastore_id` are non-blank when set; `isolation_mode` is
`ISOLATION_MODE_ISOLATED` or `ISOLATION_MODE_OPEN` (case-insensitive); a
`file_event_queue` is present only when `enable_file_events = true` (and
`enable_file_events = true` requires the queue), with exactly the fields valid
for the selected queue type; encryption details require an
`sse_encryption_details` block, allow only `AWS_SSE_S3` or `AWS_SSE_KMS`, and
allow `aws_kms_key_arn` only with `AWS_SSE_KMS`.

### `external_locations` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | External location name, unique in the metastore. Immutable. |
| `url` | `string` | — | Cloud storage path (`s3://…`, `abfss://…`, `gs://…`). Percent-encode special characters such as spaces and `&`. |
| `credential_name` | `string` | — | Name of the storage credential (for example `storage_credential_ids["root"]` from `databricks/storage-credential`). |
| `comment` | `string` | `null` | Free-form description. |
| `owner` | `string` | `null` | Location owner (user, group or service principal). |
| `read_only` | `bool` | `null` | Indicates the location is read-only. |
| `fallback` | `bool` | `null` | Fall back to cluster credentials when UC credentials are insufficient (disabled when omitted). |
| `skip_validation` | `bool` | `null` | Skip validation on save. |
| `enable_file_events` | `bool` | `null` | Managed file events. `null` (omitted) preserves the workspace default; `false` disables them explicitly; `true` requires `file_event_queue`. |
| `force_destroy` | `bool` | `false` | Delete despite dependents. |
| `force_update` | `bool` | `false` | Update despite dependents. |
| `isolation_mode` | `string` | `null` | `ISOLATION_MODE_ISOLATED` or `ISOLATION_MODE_OPEN` (case-insensitive). |
| `metastore_id` | `string` | `null` | Parent metastore ID when the provider cannot infer it. |
| `encryption_details` | `object` | `null` | Optional server-side encryption block; see below. |
| `file_event_queue` | `object` | `null` | Optional managed file-events queue; see below. |

### `encryption_details` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `sse_encryption_details.algorithm` | `string` | `null` | `AWS_SSE_S3` or `AWS_SSE_KMS` (case-insensitive). |
| `sse_encryption_details.aws_kms_key_arn` | `string` | `null` | ARN of the SSE-KMS key; only valid with `AWS_SSE_KMS`. |

### `file_event_queue` object

`type` is case-insensitive and selects exactly one provider queue block. Only
the fields listed for each type may be set.

| `type` | Required fields | Description |
|---|---|---|
| `managed_pubsub` | — | Databricks-managed Google Pub/Sub. |
| `managed_sqs` | — | Databricks-managed AWS SQS. |
| `managed_aqs` | `resource_group`, `subscription_id` | Databricks-managed Azure Queue Storage. |
| `provided_pubsub` | `subscription_name` | Existing Google Pub/Sub subscription. |
| `provided_aqs` | `queue_url` | Existing Azure Storage queue URL. |
| `provided_sqs` | `queue_url` | Existing AWS SQS queue URL. |

`type` is case-insensitive; all other optional fields not required by the
selected type must be omitted. The provider conflicts all queue sub-blocks; the
module validates the same single-choice rule plus per-type requiredness.

## Outputs

| Name | Description |
|---|---|
| `external_location_ids` | Map of location key => provider ID (the location name). |
| `external_location_credential_ids` | Map of location key => credential ID used by the location. |
| `effective_enable_file_events` | Map of location key => effective managed file events state reported by the API, including workspace defaults. |

## Example

```hcl
external_locations = {
  "landing" = {
    name            = "example-landing"
    url             = "s3://example-bucket/landing"
    credential_name = "example-aws-root"
    comment         = "managed by terraform"
  }
  "events" = {
    name               = "example-events"
    url                = "s3://example-bucket/events"
    credential_name    = "example-aws-root"
    enable_file_events = true
    file_event_queue   = { type = "managed_sqs" }
    encryption_details = {
      sse_encryption_details = { algorithm = "AWS_SSE_KMS", aws_kms_key_arn = "arn:aws:kms:us-east-1:111111111111:key/example" }
    }
  }
}
```

## Import

| Resource | ID |
|---|---|
| `databricks_external_location` | `<name>` |

## Notes

- `enable_file_events = true` requires a queue configuration; omitting
  `enable_file_events` leaves the workspace default untouched and forbids a
  queue here. Set `enable_file_events = false` explicitly to disable file
  events even on workspaces that enable them by default (provider 1.148.0+).
- The provider schema exposes `effective_file_event_queue` as computed; the
  module outputs only `effective_enable_file_events`. Queue resource IDs are
  managed by the provider.
- Not in this module: `access_point` (removed from the provider in 1.81.0 and
  absent from the 1.148.0 schema), `provider_config`, and the storage
  credential or cloud bucket policy itself.
- The URL and credential name are not checked against remote state; an
  invalid URL or inaccessible credential fails at apply.
- Map keys must be known at plan time. Explicit null map elements are outside
  the contract and surface as conversion errors.
