# aws/kinesis

Map-keyed module for Amazon Kinesis Data Streams: streams with provisioned or
on-demand capacity, retention, encryption, enhanced fan-out consumers, and
shard-level metric selection.

Kinesis Data Firehose delivery streams are intentionally out of scope.

> **Provider floor** — verified against the `aws` provider 6.75.0. Pin the
> provider at your root; the attributes used here are stable across recent 6.x
> releases.

## Behaviour notes

- Provisioned streams require `shard_count`; on-demand streams must leave it
  null. Setting `stream_mode = "ON_DEMAND"` on an existing provisioned stream
  requires removing `shard_count` in the same change (validated client-side).
- Deleting a stream that still has registered consumers fails unless
  `enforce_consumer_deletion = true`, which deregisters them first.
- `max_record_size_in_kib` accepts 1024-10240. The default is 1024.
- `shard_level_metrics` takes an explicit metric list; AWS documents that the
  `ALL` shorthand should not be used.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `streams` | `map(object)` | `{}` | Map of streams keyed by an arbitrary unique identifier. |
| `stream_consumers` | `map(object)` | `{}` | Map of enhanced fan-out consumers keyed by an arbitrary unique identifier. |

### `streams` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Stream name, 1-128 characters of alphanumerics, `_`, `.` and `-`. |
| `stream_mode` | `string` | `null` | `PROVISIONED` or `ON_DEMAND`; null uses the provider default (`PROVISIONED`). |
| `shard_count` | `number` | `null` | Shard count for provisioned streams; must be null for `ON_DEMAND`. |
| `retention_period` | `number` | `null` | Data retention in hours, 24-8760. |
| `encryption_type` | `string` | `null` | `NONE` or `KMS`; null uses the provider default (`NONE`). |
| `kms_key_id` | `string` | `null` | Customer-managed KMS key ID, ARN, alias name or alias ARN; must be null when `encryption_type = "NONE"`. |
| `enforce_consumer_deletion` | `bool` | `false` | Deregister all consumers before destroying the stream. |
| `max_record_size_in_kib` | `number` | `null` | Maximum record size in KiB, 1024-10240. |
| `shard_level_metrics` | `set(string)` | `[]` | Shard-level CloudWatch metrics to enable. |
| `warm_throughput_mib_ps` | `number` | `null` | Target warm throughput in MiB/s. |
| `tags` | `map(string)` | `{}` | Tags; merged with `Name = name`. |
| `timeouts` | `object` | `null` | Optional `create`, `update`, `delete` timeouts. |

### `stream_consumers` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Consumer name, 1-128 characters of alphanumerics, `_`, `.` and `-`. Unique per stream. |
| `stream_key` | `string` | `null` | Key of an in-module entry in `streams`. Set exactly one of `stream_key` or `stream_arn`. |
| `stream_arn` | `string` | `null` | ARN of an existing stream outside this module. |
| `tags` | `map(string)` | `{}` | Tags; merged with `Name = name`. |

## Outputs

`stream_names` — map of stream key => stream name (the import ID).
`stream_arns` — map of stream key => stream ARN.
`stream_ids` — map of stream key => stream ID (same as the ARN).
`consumer_arns` — map of consumer key => consumer ARN.
`consumer_creation_timestamps` — map of consumer key => creation timestamp.

## Example

```hcl
streams = {
  "events" = {
    name             = "example-events"
    stream_mode      = "ON_DEMAND"
    retention_period = 48
    encryption_type  = "KMS"
    kms_key_id       = dependency.kms.outputs.key_arns["streams"]
    shard_level_metrics = [
      "IncomingBytes",
      "OutgoingBytes",
    ]
    tags = { Environment = "prod" }
  }
}

stream_consumers = {
  "analytics" = {
    name       = "example-analytics"
    stream_key = "events"
  }
}
```

## Import

`aws_kinesis_stream` — stream name.
`aws_kinesis_stream_consumer` — consumer ARN (`arn:aws:kinesis:<region>:<account>:stream/<stream>/consumer/<consumer>:<epoch>`).
