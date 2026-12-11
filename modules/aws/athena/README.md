# aws/athena

Map-keyed module for Amazon Athena: workgroups with result, monitoring,
encryption and Identity Center configuration, provisioned capacity
reservations, and saved named queries.

> **Provider floor** — verified against the `aws` provider 6.75.0. Pin the
> provider at your root; the blocks used here are stable across recent 6.x
> releases.

## Behaviour notes

- `query_results_s3_access_grants_configuration` requires
  `identity_center_configuration.enable_identity_center = true` in the same
  workgroup (validated client-side).
- `result_configuration.encryption_configuration.kms_key_arn` is required when
  the encryption option is `SSE_KMS` or `CSE_KMS`.
- `result_configuration.acl_configuration.s3_acl_option` only accepts
  `BUCKET_OWNER_FULL_CONTROL`.
- Deleting a workgroup that still owns named queries fails unless
  `force_destroy = true` is set on the workgroup.
- Capacity reservations are billed while they exist; `target_dpus` must be at
  least 24.
- Named queries resolve their workgroup from an in-module `workgroup_key`, an
  external `workgroup` name, or default to `primary`.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `workgroups` | `map(object)` | `{}` | Map of Athena workgroups keyed by an arbitrary unique identifier. |
| `capacity_reservations` | `map(object)` | `{}` | Map of capacity reservations keyed by an arbitrary unique identifier. |
| `named_queries` | `map(object)` | `{}` | Map of saved named queries keyed by an arbitrary unique identifier. |

### `workgroups` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Workgroup name, 1-128 characters of alphanumerics, `_`, `.` and `-`. |
| `description` | `string` | `null` | Workgroup description. |
| `state` | `string` | `null` | `ENABLED` or `DISABLED`; null uses the provider default. |
| `force_destroy` | `bool` | `false` | Allow deletion of a workgroup that still owns named queries. |
| `tags` | `map(string)` | `{}` | Tags; merged with `Name = name`. |
| `configuration` | `object` | `null` | Workgroup configuration; see below. |

`configuration` attributes:

| Attribute | Type | Description |
|---|---|---|
| `bytes_scanned_cutoff_per_query` | `number` | Per-query data scan limit in bytes; at least 10485760. |
| `enable_minimum_encryption_configuration` | `bool` | Enforce a minimum encryption level for query results. |
| `enforce_workgroup_configuration` | `bool` | Workgroup settings override client-side settings. |
| `execution_role` | `string` | IAM role used for notebook sessions and Identity Center workgroups. |
| `publish_cloudwatch_metrics_enabled` | `bool` | Publish workgroup CloudWatch metrics. |
| `requester_pays_enabled` | `bool` | Allow querying Requester Pays buckets. |
| `customer_content_encryption_configuration` | `object` | `kms_key` for notebook data stores. |
| `engine_version` | `object` | `selected_engine_version` (defaults to `AUTO`). |
| `identity_center_configuration` | `object` | `enable_identity_center` and `identity_center_instance_arn`. |
| `managed_query_results_configuration` | `object` | `enabled` plus an optional `encryption_configuration.kms_key`. |
| `monitoring_configuration` | `object` | `cloud_watch_logging_configuration` (`enabled`, `log_group`, `log_stream_name_prefix`, `log_types`), `managed_logging_configuration`, `s3_logging_configuration`. |
| `query_results_s3_access_grants_configuration` | `object` | `authentication_type` (`DIRECTORY_IDENTITY`), `create_user_level_prefix`, `enable_s3_access_grants`; requires Identity Center. |
| `result_configuration` | `object` | `output_location`, `expected_bucket_owner`, `acl_configuration.s3_acl_option`, `encryption_configuration` (`encryption_option`, `kms_key_arn`). |

### `capacity_reservations` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Reservation name, 1-128 characters. |
| `target_dpus` | `number` | — | Requested DPUs; at least 24. |
| `tags` | `map(string)` | `{}` | Tags; merged with `Name = name`. |
| `timeouts` | `object` | `null` | Optional `create`, `update`, `delete` timeouts. |

### `named_queries` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Query name. |
| `database` | `string` | — | Database the query runs against. |
| `query` | `string` | — | SQL statement. |
| `description` | `string` | `null` | Query description. |
| `workgroup_key` | `string` | `null` | Key of an in-module entry in `workgroups`. |
| `workgroup` | `string` | `null` | Existing external workgroup name; defaults to `primary` when both are null. |

## Outputs

`workgroup_ids` — map of workgroup key => workgroup name (the import ID).
`workgroup_arns` — map of workgroup key => workgroup ARN.
`workgroup_engine_versions` — map of workgroup key => effective engine version.
`capacity_reservation_arns` — map of reservation key => reservation ARN.
`capacity_reservation_allocated_dpus` — map of reservation key => allocated DPUs.
`named_query_ids` — map of named query key => named query ID.

## Example

```hcl
workgroups = {
  "analytics" = {
    name = "example-analytics"
    configuration = {
      enforce_workgroup_configuration    = true
      publish_cloudwatch_metrics_enabled = true
      bytes_scanned_cutoff_per_query     = 10737418240
      result_configuration = {
        output_location = "s3://example-athena-results/"
        encryption_configuration = {
          encryption_option = "SSE_KMS"
          kms_key_arn       = dependency.kms.outputs.key_arns["athena"]
        }
      }
    }
  }
}

named_queries = {
  "daily-counts" = {
    name          = "example-daily-counts"
    database      = "example_catalog"
    query         = "SELECT count(*) FROM events"
    workgroup_key = "analytics"
  }
}
```

## Import

`aws_athena_workgroup` — workgroup name.
`aws_athena_capacity_reservation` — reservation name.
`aws_athena_named_query` — named query ID.
