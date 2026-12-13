# snowflake/external-table

Map-keyed module for Snowflake external tables over existing stages. Each entry
creates one `snowflake_external_table`; the `database` and `schema` must already
exist, and `location` points at a stage (e.g. from `snowflake/stage`).

**Provider preview feature** — `snowflake_external_table` requires
`preview_features_enabled = ["snowflake_external_table_resource"]` in the
consumer's `snowflake` provider block, or the resource is unknown to Terraform.
Preview resources can change without a provider major bump.

Requires the `snowflake` provider (`snowflakedb/snowflake`, Terraform-only —
OpenTofu is not tested against it) version 2.5.0 or newer (the mapped attributes
are present from that release); configure it at the consumer unit level.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `external_tables` | `map(object)` | `{}` | Map of external tables keyed by an arbitrary unique ID. |

Plan-time validation: `database`, `schema`, `name` and column names contain none
of the characters the provider excludes on identifiers (`"`, `|`, `.`),
`location` carries the `@` stage prefix, `file_format` is non-blank, each table
has at least one column with unique names (case-insensitive), `table_format` is
unset or `delta` (case-insensitive), Delta Lake entries leave both refresh flags
off, omit `pattern`/`aws_sns_topic` and start `file_format` with
`TYPE = PARQUET` or a `FORMAT_NAME` clause (the named format's underlying type
is not verified locally), and `(database, schema, name)` triples are unique
case-insensitively.

### `external_tables` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `database` | `string` | — | Existing database identifier containing the external table. |
| `schema` | `string` | — | Existing schema identifier containing the external table. |
| `name` | `string` | — | External table identifier; unique within the schema. Changing it recreates the table. |
| `location` | `string` | — | Stage reference with the `@` prefix, e.g. `"@DB.SCHEMA.STAGE"` or `"@${module.stages.stage_fully_qualified_names["key"]}"`. The stage's URL points at the bucket; the external table reads its files. |
| `file_format` | `string` | — | Raw SQL file-format clause sent verbatim inside `FILE_FORMAT (...)`: `"TYPE = PARQUET"`, `"TYPE = CSV FIELD_DELIMITER = ';'"`, or `"FORMAT_NAME = 'DB.SCHEMA.FMT'"` for a named format. |
| `columns` | `list(object)` | — | Ordered column definitions (at least one). See below. |
| `partition_by` | `list(string)` | `null` | Partition **column names**, each declared in `columns` with a partition expression as its `as` clause (e.g. `SPLIT_PART(METADATA$FILENAME, '/', 3)`); passed verbatim into `PARTITION BY (...)`. Not a list of expressions. |
| `pattern` | `string` | `null` | Regex on file names/paths under the stage. Standard external tables only; rejected for Delta. |
| `table_format` | `string` | `null` | `delta` for Delta Lake external tables; anything else is rejected at plan time. The module lowercases it and forces both refresh flags to false. |
| `auto_refresh` | `bool` | `null` | Refresh metadata when files arrive. Unset ⇒ the provider default `true`; forced to `false` for Delta. Needs cloud event notifications (S3: `aws_sns_topic`; Azure/GCP: notification wiring this resource does not expose — leave off and refresh manually). |
| `refresh_on_create` | `bool` | `null` | Refresh metadata when the table is created. Unset ⇒ the provider default `true`; forced to `false` for Delta. |
| `aws_sns_topic` | `string` | `null` | SNS topic ARN for S3 auto-refresh notifications. Standard external tables only; rejected for Delta. Changing a supplied topic recreates the table, and external drift is not detected. |
| `copy_grants` | `bool` | `null` | Retain grants when the table is recreated with `CREATE OR REPLACE`. Unset ⇒ the provider default `false`. |
| `comment` | `string` | `null` | Free-form description shown in `SHOW EXTERNAL TABLES`. |

### `columns` entries

| Attribute | Type | Description |
|---|---|---|
| `name` | `string` | Column name; unique within the table. |
| `type` | `string` | Snowflake data type, e.g. `VARIANT`, `VARCHAR(100)`, `NUMBER(38,0)`, `TIMESTAMP_NTZ(9)`. |
| `as` | `string` | Expression deriving the value from the staged file, e.g. `value:id::number` (JSON) or `$1::varchar` (CSV). |

## Outputs

| Name | Description |
|---|---|
| `external_table_fully_qualified_names` | Map of key => fully qualified name (quoted form). Use in SELECTs, grants and streams. |
| `external_table_ids` | Map of key => Terraform provider ID (pipe-separated `database\|schema\|name`, used for imports). |
| `external_table_owners` | Map of key => owning role name as reported by Snowflake. |

## Example

```hcl
external_tables = {
  "raw_events" = {
    database    = "DB_ANALYTICS"
    schema      = "RAW"
    name        = "EXT_RAW_EVENTS"
    location    = "@${module.raw_stages.stage_fully_qualified_names["landing_s3"]}"
    file_format = "TYPE = JSON"
    columns = [
      { name = "ID", type = "NUMBER(38,0)", as = "value:id::number" },
      { name = "PAYLOAD", type = "VARIANT", as = "value" },
      { name = "SRC_DAY", type = "DATE", as = "TO_DATE(SPLIT_PART(METADATA$FILENAME, '/', 3))" },
    ]
    partition_by = ["SRC_DAY"]
    comment      = "Raw events from the landing stage"
  }
  "delta_snapshots" = {
    database          = "DB_ANALYTICS"
    schema            = "RAW"
    name              = "EXT_DELTA_SNAPSHOTS"
    location          = "@DB_ANALYTICS.RAW.STAGE_DELTA"
    file_format       = "TYPE = PARQUET"
    table_format      = "DELTA"
    auto_refresh      = false
    refresh_on_create = false
    columns = [
      { name = "SNAPSHOT", type = "VARIANT", as = "value" },
    ]
  }
}
```

## Notes

- The role running Terraform needs CREATE EXTERNAL TABLE on the target schema
  and USAGE on the stage; querying the table needs SELECT on it.
- Auto-refresh uses cloud event notifications on the stage, not a directory
  table: S3 takes `aws_sns_topic` (or notifications configured outside
  Terraform), and the provider exposes no Azure/GCP `INTEGRATION` attribute on
  this resource — leave `auto_refresh` off there and run
  `ALTER EXTERNAL TABLE ... REFRESH` on a schedule.
- Delta Lake external tables cannot auto-refresh: Snowflake requires
  `REFRESH_ON_CREATE = FALSE` and `AUTO_REFRESH = FALSE`, require Parquet, and
  ignore `PATTERN`/`AWS_SNS_TOPIC`. The module forces both flags false and
  rejects the other fields. For the format it checks that `file_format` starts
  with `TYPE = PARQUET` or a `FORMAT_NAME` clause — a named format's underlying
  type is not verified locally. Refresh Delta metadata with
  `ALTER EXTERNAL TABLE ... REFRESH` after each transaction-log update.
- `file_format` is not parsed by the module or the provider — it lands verbatim
  between `FILE_FORMAT (` and `)`. Use `snowflake/file-format`'s
  `file_format_fully_qualified_names` inside a `FORMAT_NAME = '...'` clause to
  reuse a named format.
- `partition_by` lists partition column names, not expressions: declare each
  partition column in `columns` with its expression as the `as` clause (the
  example derives `SRC_DAY` from `METADATA$FILENAME`), then reference the name.
  Delta Lake partitioning comes from the transaction log.
- `auto_refresh`, `refresh_on_create` and `copy_grants` default at the provider
  level (`true`, `true`, `false`), not at Snowflake's — leaving them unset lets
  the provider apply those defaults (except for Delta, where the module forces
  the flags false).
- Tag blocks are deprecated in the provider and not mapped here; tag the
  objects consumer-side.

## Import

The ID is pipe-separated (`database|schema|name`):

```shell
terraform import 'snowflake_external_table.external_table["raw_events"]' 'DB_ANALYTICS|RAW|EXT_RAW_EVENTS'
```
