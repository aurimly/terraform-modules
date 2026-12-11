# aws/glue

Map-keyed module for AWS Glue: Data Catalog databases and tables (including
Iceberg via `open_table_format_input`), crawlers with S3/JDBC/DynamoDB/MongoDB/
catalog/Delta/Hudi/Iceberg targets, and ETL jobs.

> **Provider floor** — verified against the `aws` provider 6.75.0. Pin the
> provider at your root; the blocks used here are stable across recent 6.x
> releases.

## Behaviour notes

- Glue catalog tables have no `tags` attribute in the provider; do not expect
  tags to be managed here.
- `open_table_format_input` and `partition_index` cannot be added to an
  existing table, and `iceberg_input.metadata_operation` only accepts
  `CREATE`. Treat format/index changes as a table replacement.
- Crawlers must populate at least one target list. `CRAWL_EVENT_MODE`
  additionally requires an S3 event-queue target (`event_queue_arn`).
- A `pythonshell` job uses `max_capacity` (0.0625 or 1.0), not
  `number_of_workers` + `worker_type`; the module rejects setting both
  capacity styles but leaves the pythonshell-specific choice to AWS.
- Crawler/table/database/job names are validated for length only (non-empty,
  at most 255 characters); Glue identifier rules are not consistently
  documented and rejecting an existing catalog name would be worse than
  letting the API answer.
- `database_key` / `crawler database_key` resolve to an in-module database
  name; use `database_name` for a catalog database managed elsewhere.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `databases` | `map(object)` | `{}` | Map of catalog databases keyed by an arbitrary unique identifier. |
| `tables` | `map(object)` | `{}` | Map of catalog tables keyed by an arbitrary unique identifier. |
| `crawlers` | `map(object)` | `{}` | Map of crawlers keyed by an arbitrary unique identifier. |
| `jobs` | `map(object)` | `{}` | Map of ETL jobs keyed by an arbitrary unique identifier. |

### `databases` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Database name, up to 255 characters. |
| `description` | `string` | `null` | Database description. |
| `location_uri` | `string` | `null` | Default S3 location for the database. |
| `catalog_id` | `string` | `null` | Catalog ID (account ID) when not the provider default. |
| `parameters` | `map(string)` | `{}` | Database parameters. |
| `tags` | `map(string)` | `{}` | Tags; merged with `Name = name`. |
| `create_table_default_permissions` | `list(object)` | `[]` | `permissions` set plus an optional `principal.data_lake_principal_identifier`. |
| `federated_database` | `object` | `null` | `connection_name` and `identifier` for a federated database. |
| `target_database` | `object` | `null` | Required `catalog_id` and `database_name`, plus optional `region`. |

### `tables` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Table name, up to 255 characters. Unique per database. |
| `database_key` | `string` | `null` | Key of an in-module entry in `databases`. Set exactly one of `database_key` or `database_name`. |
| `database_name` | `string` | `null` | Existing external database name. |
| `catalog_id` | `string` | `null` | Catalog ID when not the provider default. |
| `description` | `string` | `null` | Table description. |
| `owner` | `string` | `null` | Table owner. |
| `retention` | `number` | `null` | Retention in days. |
| `table_type` | `string` | `null` | Table type, for example `EXTERNAL_TABLE` or `VIRTUAL_VIEW`. |
| `parameters` | `map(string)` | `{}` | Table parameters. |
| `partition_keys` | `list(object)` | `[]` | `name` (required), `type`, `comment`, `parameters`. |
| `partition_indexes` | `list(object)` | `[]` | `index_name` and `keys`; at most 3 (provider limit). |
| `storage_descriptor` | `object` | `null` | Location/format fields, `columns`, `schema_reference`, `ser_de_info`, `skewed_info`, `sort_columns`. |
| `view_definition` | `object` | `null` | `definer`, `is_protected`, `refresh_seconds`, `last_refresh_type`, version fields, and `representations`. Mutually exclusive with `view_original_text`. |
| `view_expanded_text` | `string` | `null` | Expanded view SQL. |
| `view_original_text` | `string` | `null` | Original view SQL. |
| `open_table_format_input` | `object` | `null` | Iceberg input: `iceberg_input.metadata_operation` (`CREATE`), optional `version` and `iceberg_table_input` (`location`, `properties`, `partition_spec`, `schema`, `sort_order`). |
| `target_table` | `object` | `null` | Required `catalog_id`, `database_name` and `name`, plus optional `region`. |

### `crawlers` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Crawler name, up to 255 characters. |
| `role` | `string` | — | IAM role ARN used by the crawler. |
| `database_key` | `string` | `null` | Key of an in-module entry in `databases`. Set exactly one of `database_key` or `database_name`. |
| `database_name` | `string` | `null` | Existing external database name. |
| `description` | `string` | `null` | Crawler description. |
| `schedule` | `string` | `null` | Cron schedule expression. |
| `classifiers` | `list(string)` | `[]` | Custom classifier names. |
| `table_prefix` | `string` | `null` | Prefix added to crawled table names. |
| `security_configuration` | `string` | `null` | Glue security configuration name. |
| `configuration` | `string` | `null` | Crawler configuration JSON. |
| `tags` | `map(string)` | `{}` | Tags; merged with `Name = name`. |
| `s3_targets` | `list(object)` | `[]` | `path` (required), `connection_name`, `exclusions`, `sample_size`, `event_queue_arn`, `dlq_event_queue_arn`. |
| `jdbc_targets` | `list(object)` | `[]` | `connection_name` and `path` (required), `exclusions`, `enable_additional_metadata`. |
| `dynamodb_targets` | `list(object)` | `[]` | `path` (required), `scan_all`, `scan_rate`. |
| `mongodb_targets` | `list(object)` | `[]` | `connection_name` and `path` (required), `scan_all`. |
| `catalog_targets` | `list(object)` | `[]` | `database_name` and `tables` (required), `connection_name`, event queue ARNs. |
| `delta_targets` | `list(object)` | `[]` | `delta_tables` and `write_manifest` (required), `connection_name`, `create_native_delta_table`. |
| `hudi_targets` | `list(object)` | `[]` | `paths` and `maximum_traversal_depth` 1-20 (required), `connection_name`, `exclusions`. |
| `iceberg_targets` | `list(object)` | `[]` | Same shape as `hudi_targets`. |
| `schema_change_policy` | `object` | `null` | `delete_behavior` (`LOG`, `DELETE_FROM_DATABASE`, `DEPRECATE_IN_DATABASE`) and `update_behavior` (`LOG`, `UPDATE_IN_DATABASE`). |
| `recrawl_policy` | `object` | `null` | `recrawl_behavior` (`CRAWL_EVENT_MODE`, `CRAWL_EVERYTHING`, `CRAWL_NEW_FOLDERS_ONLY`). |
| `lineage_configuration` | `object` | `null` | `crawler_lineage_settings` (`ENABLE` or `DISABLE`). |
| `lake_formation_configuration` | `object` | `null` | `account_id`, `use_lake_formation_credentials`. |

### `jobs` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Job name, up to 255 characters. |
| `role_arn` | `string` | — | IAM role ARN used by the job. |
| `command` | `object` | — | Required `script_location`; optional `name` (`glueetl`, `pythonshell`, `glueray`, `gluestreaming`), `python_version`, `runtime`. |
| `description` | `string` | `null` | Job description. |
| `glue_version` | `string` | `null` | Glue version, for example `5.0`. |
| `worker_type` | `string` | `null` | `Standard`, `G.025X`, `G.1X`, `G.2X`, `G.4X`, `G.8X`, `G.12X`, `G.16X`, `R.1X`, `R.2X`, `R.4X`, `R.8X`, `Z.2X`. |
| `number_of_workers` | `number` | `null` | Worker count; requires `worker_type`. Mutually exclusive with `max_capacity`. |
| `max_capacity` | `number` | `null` | DPU capacity for `pythonshell` jobs (0.0625 or 1.0). |
| `execution_class` | `string` | `null` | `FLEX` or `STANDARD`. |
| `job_mode` | `string` | `null` | `SCRIPT`, `NOTEBOOK` or `VISUAL`. |
| `job_run_queuing_enabled` | `bool` | `null` | Enable job run queuing. |
| `maintenance_window` | `string` | `null` | Maintenance window for streaming jobs. |
| `max_retries` | `number` | `null` | Retry count. |
| `timeout` | `number` | `null` | Job timeout in minutes. |
| `connections` | `list(string)` | `null` | Glue connection names. |
| `default_arguments` | `map(string)` | `null` | Default job arguments. |
| `non_overridable_arguments` | `map(string)` | `null` | Arguments consumers cannot override. |
| `security_configuration` | `string` | `null` | Glue security configuration name. |
| `tags` | `map(string)` | `{}` | Tags; merged with `Name = name`. |
| `execution_property` | `object` | `null` | `max_concurrent_runs`. |
| `notification_property` | `object` | `null` | `notify_delay_after`. |
| `source_control_details` | `object` | `null` | `auth_strategy`, `auth_token`, `branch`, `folder`, `last_commit_id`, `owner`, `provider`, `repository`. |

## Outputs

`database_arns` — map of database key => database ARN.
`database_ids` — map of database key => database ID.
`table_arns` — map of table key => table ARN.
`crawler_arns` — map of crawler key => crawler ARN.
`job_arns` — map of job key => job ARN.

## Example

```hcl
databases = {
  "raw" = {
    name        = "example_raw"
    description = "Raw event data"
  }
}

tables = {
  "events" = {
    name         = "events"
    database_key = "raw"
    storage_descriptor = {
      location      = "s3://example-bucket/events/"
      input_format  = "org.apache.hadoop.mapred.TextInputFormat"
      output_format = "org.apache.hadoop.hive.ql.io.HiveIgnoreKeyTextOutputFormat"
      columns = [
        { name = "id", type = "string" },
        { name = "ts", type = "timestamp" },
      ]
    }
  }
}

crawlers = {
  "raw-s3" = {
    name         = "example-raw-s3"
    role         = dependency.iam.outputs.role_arns["glue"]
    database_key = "raw"
    s3_targets = [
      { path = "s3://example-bucket/events/" },
    ]
  }
}

jobs = {
  "transform" = {
    name     = "example-transform"
    role_arn = dependency.iam.outputs.role_arns["glue"]
    command = {
      script_location = "s3://example-bucket/scripts/transform.py"
      name            = "glueetl"
      python_version  = "3"
    }
    glue_version      = "5.0"
    worker_type       = "G.1X"
    number_of_workers = 2
  }
}
```

## Import

`aws_glue_catalog_database` — `catalog-id:database-name` (or the database name
when the catalog is the provider default).
`aws_glue_catalog_table` — `catalog-id:database-name:table-name`.
`aws_glue_crawler` — crawler name.
`aws_glue_job` — job name.
