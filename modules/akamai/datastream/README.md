# akamai/datastream

Map-keyed module for Akamai DataStream 2: streams
(`akamai_datastream`) with log-type datasets (CDN, AppSec, AnswerX),
delivery configuration, and exactly one of the 14 destination
connectors (file-based, SIEM, and observability endpoints).

Researched against provider 12.x source; the `required_providers` floor
stays the repo-wide akamai `>= 12.0.0`.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `streams` | `map(object)` | — | Streams, keyed by an arbitrary unique ID. |

### `streams` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `stream_name` | `string` | — | Stream name; unique. |
| `log_type` | `string` | `CDN` | `CDN`, `APPSEC` or `ANSWERX` (validated). Immutable after creation. |
| `active` | `bool` | `false` | Create the stream already activated — avoids a second activation round-trip. |
| `contract_id` | `string` | `null` | Contract (`ctr_` prefix accepted); **required for every non-CDN log type** (validated). |
| `group_id` | `string` | `null` | Group (`grp_` prefix accepted); **required for every non-CDN log type** (validated). |
| `sampling_percentage` | `number` | `null` | 1–100 (validated). |
| `notification_emails` | `list(string)` | `null` | Addresses notified on stream errors. |
| `collect_midgress` | `bool` | `null` | Include midgress traffic in CDN logs. |
| `dataset_fields` | `list(number)` | `null` | Field IDs — look them up consumer-side with the `akamai_datastream_dataset_fields` data source. Required for CDN and ANSWERX. |
| `properties` | `list(string)` | `null` | Property IDs — wire from `akamai/property` outputs. Required for CDN; forbidden for APPSEC/ANSWERX. |
| `app_sec_configs` | `list(number)` | `null` | AppSec security-config IDs. Required for APPSEC only. |
| `service_ids` | `set(number)` | `null` | AnswerX service IDs. Required for ANSWERX only. |
| `delivery_configuration` | `object` | — | Required — see below. |
| `destination` | `object` | — | Exactly one connector — see below. |

### Log-type field matrix

| `log_type` | required | forbidden |
|---|---|---|
| `CDN` | `properties`, `dataset_fields` | `app_sec_configs`, `service_ids` |
| `APPSEC` | `app_sec_configs` | `dataset_fields`, `properties`, `service_ids` |
| `ANSWERX` | `dataset_fields`, `service_ids` | `properties`, `app_sec_configs` |

### `delivery_configuration` object

`{format (STRUCTURED or JSON, required, validated), field_delimiter
(required with the value SPACE for STRUCTURED, must be absent for JSON
— validated), frequency (required; {interval_in_secs, 30 or 60,
validated} — omit interval_in_secs for the 30-second default),
upload_file_prefix (default ak, at most
200 chars), upload_file_suffix (default ds, at most 10 chars)}`.
Prefix/suffix apply to file-based connectors only
(azure, gcs, oracle, s3, s3_compatible — the HTTP-based connectors
ignore them). The `new_relic`, `elasticsearch`, `trafficpeak` and
`dynatrace` connectors accept JSON format only (validated).

### `destination` object

`{type, display_name, <type-fields>}` — the connector object must match
`type` (validated); the provider accepts exactly one connector per
stream.

| `type` | Required fields | Optional fields |
|---|---|---|
| `s3` | access_key, secret_access_key, bucket, region, path | — |
| `s3_compatible` | access_key, secret_access_key, bucket, endpoint, region | path |
| `azure` | access_key, account_name, container_name, path | — |
| `gcs` | bucket, private_key, project_id, service_account_name | path |
| `oracle` | access_key, secret_access_key, bucket, namespace, region, path | — |
| `https` | endpoint, authentication_type | user_name, password, ca_cert, client_cert, client_key, compress_logs, content_type, custom_header_name, custom_header_value, tls_hostname |
| `splunk` | endpoint, event_collector_token | ca_cert, client_cert, client_key, compress_logs, custom_header_name, custom_header_value, tls_hostname |
| `elasticsearch` | endpoint, index_name, user_name, password | ca_cert, client_cert, client_key, content_type, custom_header_name, custom_header_value, tls_hostname |
| `datadog` | auth_token, endpoint | compress_logs, service, source, tags |
| `loggly` | auth_token, endpoint | content_type, custom_header_name, custom_header_value, tags |
| `new_relic` | auth_token, endpoint | content_type, custom_header_name, custom_header_value |
| `sumologic` | endpoint, collector_code | compress_logs, content_type, custom_header_name, custom_header_value |
| `dynatrace` | api_token, endpoint | custom_header_name, custom_header_value |
| `trafficpeak` | endpoint, authentication_type, user_name, password, content_type | compress_logs, custom_header_name, custom_header_value |

`compress_logs` is settable only on the HTTP-based connectors (the
provider computes it on the file-based ones); `m_tls` is computed
everywhere it appears — supply `ca_cert`/`client_cert`/`client_key` and
read the result, don't set it.

## Outputs

| Name | Description |
|---|---|
| `stream_ids` | Datastream IDs, keyed by key. |
| `stream_versions` | Version of each stream, keyed by key. |
| `latest_versions` | Latest activated version per stream, keyed by key. |
| `papi_json` | PAPI JSON per stream — paste it into the datastream behavior of the matching property rule tree (pair with `akamai/property`). |

## Provider

This module only declares `required_providers` (`akamai/akamai`, floor
`>= 12.0.0`), never a `provider {}` block. Configure the provider
(`.edgerc` credentials) at the consumer's Terragrunt unit and pin the
exact version at the root.

## Behavior notes

- **Versioning**: every change except `log_type` creates a new stream
  version; `log_type` is immutable (a change replaces the stream).
  `active` changes activate/deactivate the stream.
- **Pairing**: stream `properties` are property IDs from
  `akamai/property` outputs; the property rule tree's datastream
  behavior references the stream back through the `papi_json` output.
- **Credentials**: connector credentials are plain attributes — source
  sensitive values from tfvars or a secret manager consumer-side. Dataset-field
  lookup is consumer-side too (the `akamai_datastream_dataset_fields`
  data source).
- **Destroy**: no `prevent_destroy` — destroy is the retirement path.
  The provider handles deactivation during delete (it waits out
  ACTIVATING, deactivates if ACTIVATED, waits out DEACTIVATING, then
  deletes; default timeout 180 minutes, so a destroy can run long).

## Import

`akamai_datastream` ← stream id (`terraform import ... '12345'`).
APPSEC/ANSWERX streams need `log_type` set in the config for the import
read path (it derives from the config and would default to CDN).

## Example

```hcl
module "datastream" {
  source = "git::ssh://git@github.com/example/terraform-modules.git//modules/akamai/datastream?ref=v2.78.0"

  streams = {
    "www-cdn" = {
      stream_name = "example-www-cdn"
      contract_id = "ctr_1-AB12"
      group_id    = "grp_12345"
      active      = true
      sampling_percentage = 100
      notification_emails = ["logs@example.example"]
      collect_midgress    = true
      dataset_fields      = [1, 2, 3]
      properties          = ["prp_12345"]
      delivery_configuration = {
        format = "STRUCTURED"
        field_delimiter = "SPACE"
        frequency = {
          interval_in_secs = 60
        }
      }
      destination = {
        type         = "s3"
        display_name = "example-s3-logs"
        s3 = {
          access_key        = "<redacted>"
          secret_access_key = "<redacted>"
          bucket            = "example-logs"
          region            = "eu-central-1"
          path              = "cdn"
        }
      }
    }
  }
}
```
