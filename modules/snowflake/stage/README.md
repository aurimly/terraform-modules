# snowflake/stage

Map-keyed module for Snowflake stages inside existing schemas. Each entry
creates one typed resource selected by `type`: `snowflake_stage_internal`,
`snowflake_stage_external_s3`, `snowflake_stage_external_azure` or
`snowflake_stage_external_gcs`. The `database` and `schema` must already exist
(e.g. from `snowflake/database` and `snowflake/schema` or outside Terraform).

Requires the `snowflake` provider (`snowflakedb/snowflake`, Terraform-only —
OpenTofu is not tested against it) version 2.19.0 or newer: the typed stage
resources land in 2.13.0, and the S3 directory-table `aws_sns_topic` option in
2.19.0; configure the provider at the consumer unit level.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `stages` | `map(object)` | `{}` | Map of stages keyed by an arbitrary unique ID. |

Plan-time validation: `type` matches its enum (case-insensitive), `database`,
`schema` and `name` contain none of the characters the provider excludes on
identifiers (`"`, `|`, `.`), INTERNAL stages set no URL or integration while
every external stage sets both, the URL uses the type's scheme (`s3://`,
`s3gov://` or `s3china://` for S3; `azure://`; `gcs://`), `use_privatelink_endpoint`
appears only on S3 and AZURE, directory-table notification fields match the
stage type, Azure/GCS `auto_refresh` requires a non-blank
`notification_integration` (S3 may use SNS or direct notifications), and
`(database, schema, name)` triples are unique case-insensitively.

### `stages` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `database` | `string` | — | Existing database identifier containing the stage. |
| `schema` | `string` | — | Existing schema identifier containing the stage. |
| `name` | `string` | — | Stage identifier; unique within the schema. |
| `type` | `string` | — | `INTERNAL`, `S3`, `AZURE` or `GCS` (case-insensitive). Selects the resource. |
| `url` | `string` | `null` | Bucket URL: `s3://bucket/path/` (or `s3gov://` / `s3china://` for government and China partitions), `azure://account.blob.core.windows.net/container/`, `gcs://bucket/path/`. Required for external stages; rejected on INTERNAL. |
| `storage_integration` | `string` | `null` | Storage integration name (from `snowflake/storage-integration`'s `storage_integration_names` output). Required for external stages; rejected on INTERNAL. |
| `use_privatelink_endpoint` | `bool` | `null` | Use outbound private connectivity. Unset ⇒ Snowflake default. S3 and AZURE only. |
| `comment` | `string` | `null` | Free-form description shown in `SHOW STAGES`. |
| `file_format` | `object` | `null` | Named file format reference: `{ format_name = ... }`. See below. |
| `directory` | `object` | `null` | Directory-table configuration. See below. |

### `file_format` object

| Attribute | Type | Description |
|---|---|---|
| `format_name` | `string` | Fully qualified name of an existing file format, e.g. `snowflake/file-format`'s `file_format_fully_qualified_names` output (quoted `"DB"."SCHEMA"."FMT"` form). |

Inline format options (`csv`, `json`, ... blocks) are deliberately not mapped:
create the format with `snowflake/file-format` and reference it by name so pipes,
external tables and COPY statements share one definition.

### `directory` object

| Attribute | Type | Description |
|---|---|---|
| `enable` | `bool` | Enable the directory table (required when the block is set). |
| `auto_refresh` | `bool` | Refresh metadata when files arrive. Unset ⇒ Snowflake default. Azure/GCS require a non-blank `notification_integration`; S3 uses an SNS topic or direct notifications configured outside Terraform. |
| `refresh_on_create` | `bool` | Refresh metadata when the stage is created. Unset ⇒ Snowflake default. External stages only. |
| `aws_sns_topic` | `string` | SNS topic ARN carrying S3 event notifications. S3 only; optional — Snowflake also supports direct event notifications to its SQS queue, configured outside Terraform. Changing a supplied topic recreates the stage, and external drift is not detected. |
| `notification_integration` | `string` | Notification integration name for Azure Event Grid / GCP Pub/Sub auto-refresh. AZURE and GCS only. |

## Outputs

| Name | Description |
|---|---|
| `stage_fully_qualified_names` | Map of key => fully qualified name (quoted form). Use in COPY statements, `@`-prefixed external table locations and grants. |
| `stage_ids` | Map of key => Terraform provider ID (quoted `database.schema.name`, used for imports). |

## Example

```hcl
stages = {
  "raw_files" = {
    database = "DB_ANALYTICS"
    schema   = "RAW"
    name     = "STAGE_RAW_FILES"
    type     = "INTERNAL"
    directory = {
      enable = true
    }
  }
  "landing_s3" = {
    database            = "DB_ANALYTICS"
    schema              = "RAW"
    name                = "STAGE_LANDING_S3"
    type                = "S3"
    url                 = "s3://acme-raw/landing/"
    storage_integration = module.raw_storage.storage_integration_names["raw_s3"]
    file_format = {
      format_name = module.raw_formats.file_format_fully_qualified_names["events_parquet"]
    }
    directory = {
      enable        = true
      auto_refresh  = true
      aws_sns_topic = "arn:aws:sns:us-east-1:123456789012:stage-landing"
    }
  }
}
```

## Notes

- The role running Terraform needs CREATE STAGE on the target schema plus
  USAGE on the storage integration; loading through the stage also needs USAGE
  on the stage and INSERT on the target tables.
- External stages authenticate through storage integrations only. Raw
  `credentials` blocks (AWS keys, Azure SAS tokens) are deliberately not
  mapped: those values land in Terraform state, and a storage integration
  keeps credentials out of it.
- The provider models `directory.auto_refresh`, `directory.refresh_on_create`
  and `use_privatelink_endpoint` as tri-state strings; the module exposes
  `bool` and converts. Unset keeps the Snowflake default.
- Encryption blocks are not mapped: internal stages keep Snowflake-managed
  server-side encryption, and external-stage encryption follows the bucket.
  Client-side encryption master keys would land in state.
- Directory tables feed `SYSTEM$REFRESH_EXTERNAL_METADATA` workflows and
  `snowflake/stream` (streams on directory tables are not wrapped). S3
  auto-refresh accepts an SNS topic through `aws_sns_topic`; Snowflake also
  supports direct event notifications to its SQS queue, which needs no stage
  attribute and is configured outside Terraform. Azure and GCS auto-refresh
  need `notification_integration`. Without any notification channel, metadata
  refreshes only when you call `SYSTEM$REFRESH_EXTERNAL_METADATA`.
- Reordering `stages` entries causes no diff (map-keyed); renaming a stage
  recreates it.

## Import

The ID is the quoted `"<database>"."<schema>"."<name>"` triple:

```shell
terraform import 'snowflake_stage_internal.internal["raw_files"]' '"DB_ANALYTICS"."RAW"."STAGE_RAW_FILES"'
terraform import 'snowflake_stage_external_s3.s3["landing_s3"]' '"DB_ANALYTICS"."RAW"."STAGE_LANDING_S3"'
```
