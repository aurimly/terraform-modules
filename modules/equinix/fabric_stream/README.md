# equinix/fabric_stream

Map-keyed module for Equinix Fabric streams and their children. Each
`streams` entry creates one `equinix_fabric_stream`;
`subscriptions`, `alert_rules` and `attachments` reference streams by key
and create `equinix_fabric_stream_subscription` /
`equinix_fabric_stream_alert_rule` (beta upstream) /
`equinix_fabric_stream_attachment` resources against them.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `streams` | `map(object)` | — | Streams keyed by an arbitrary unique identifier. |
| `subscriptions` | `map(object)` | — | Stream subscriptions keyed by an arbitrary unique identifier. |
| `subscription_secrets` | `map(object)` | `{}` | Sensitive. Sink credentials keyed by the same keys as `subscriptions`. |
| `alert_rules` | `map(object)` | — | Stream alert rules keyed by an arbitrary unique identifier. |
| `attachments` | `map(object)` | — | Stream attachments keyed by an arbitrary unique identifier. |

### `streams/<key>` object

| Attribute | Type | Required | Description |
|---|---|---|---|
| `name` | `string` | yes | Customer-provided stream name. |
| `description` | `string` | yes | Customer-provided stream description. |
| `type` | `string` | yes | Equinix-defined streaming type (e.g. `TELEMETRY_STREAM`). |
| `project` | `object` | yes | `{ project_id = string }` — Equinix IAM project id. |

### `subscriptions/<key>` object

Subscription keys must not contain `:` — it separates stream and
subscription in the composite resource key (validated).

| Attribute | Type | Required | Description |
|---|---|---|---|
| `stream_key` | `string` | yes | Key into `streams` (validated to exist). |
| `name` | `string` | yes | Customer-provided subscription name. |
| `description` | `string` | yes | Customer-provided subscription description. |
| `type` | `string` | no | Defaults to `STREAM_SUBSCRIPTION`. |
| `enabled` | `bool` | yes | Subscription enabled status. |
| `event_selector` | `object` | no | `{ include = list(string), except = list(string) }` — event patterns (e.g. `equinix.fabric.connection.*`). |
| `metric_selector` | `object` | no | Same shape as `event_selector`, for metrics. |
| `sink` | `object` | yes | Subscriber details (below). |

### `sink` object

| Attribute | Type | Required | Description |
|---|---|---|---|
| `type` | `string` | yes | Subscriber type. Not a published closed set; provider examples use `SPLUNK_HEC`, `SLACK`, `PAGERDUTY`, `DATADOG`, `TEAMS`, `SERVICENOW`, `WEBHOOK`. |
| `uri` | `string` | no | Publicly reachable http endpoint (`uri` or `host` depending on the sink type). |
| `host` | `string` | no | Known hostname of certain sink products (e.g. PagerDuty, Datadog, ServiceNow). |
| `batch_enabled` | `bool` | no | Enable batch delivery. |
| `batch_size_max` | `number` | no | Maximum batch size when batching. |
| `batch_wait_time_max` | `number` | no | Maximum batch wait time when batching. |
| `settings` | `object` | no | `{ event_index, event_uri, format, metric_index, metric_uri, source }` — sink-specific. |
| `credential` | `object` | no | `{ type = string, username = string }` — non-secret parts. The secrets come from `subscription_secrets`. |

### `subscription_secrets` map

| Key | Value |
|---|---|
| `<subscriptions key>` | `{ access_token, api_key, integration_key, password, application_key }`, all optional. The first four fill `sink.credential`; `application_key` fills `sink.settings`. |

### `alert_rules/<key>` object

Beta upstream — the schema may change ahead of general availability.
Keys must not contain `:` (validated). `detection_method` thresholds are
strings upstream; pass them as strings.

| Attribute | Type | Required | Description |
|---|---|---|---|
| `stream_key` | `string` | yes | Key into `streams` (validated to exist). |
| `name` | `string` | yes | Customer-provided alert rule name. |
| `description` | `string` | yes | Customer-provided alert rule description. |
| `type` | `string` | yes | Alert rule type (e.g. `METRIC_ALERT`). |
| `enabled` | `bool` | no | Alert rule enabled status. |
| `metric_selector` | `object` | yes | `{ include = list(string) }`. |
| `resource_selector` | `object` | yes | `{ include = list(string) }` (e.g. `*/connections/<connection_id>`). |
| `detection_method` | `object` | yes | `{ type, operand, window_size, warning_threshold, critical_threshold }`; all but `type` optional strings. |

### `attachments/<key>` object

Keys must not contain `:` (validated). One attachment per
(stream, asset, asset_id) triple (validated).

| Attribute | Type | Required | Description |
|---|---|---|---|
| `stream_key` | `string` | yes | Key into `streams` (validated to exist). |
| `asset` | `string` | yes | Equinix-defined asset category — matches the product name the asset belongs to. |
| `asset_id` | `string` | yes | UUID of the asset being attached (consumer-side, e.g. a `fabric_connection`, `fabric_cloud_router` or `fabric_network` uuid). |
| `metrics_enabled` | `bool` | no | Enable metrics for this attachment. Not supported for projects or organizations (always false there). |

## Outputs

| Name | Description |
|---|---|
| `streams` | Map of stream key → `{ uuid, id, state, href, assets_count, stream_subscriptions_count }`. |
| `subscriptions` | Map of subscription key → `{ uuid, state, href }`, keyed by the same keys as `var.subscriptions`. |
| `alert_rules` | Map of alert rule key → `{ uuid, state, href }`, keyed by the same keys as `var.alert_rules`. |
| `attachments` | Map of attachment key → `{ uuid, attachment_status, type, href }`, keyed by the same keys as `var.attachments`. |

## Provider

This module only declares `required_providers` (`equinix/equinix`, floor
`>= 5.0.0`), never a `provider {}` block. Configure the provider (auth token
or `client_id`/`client_secret`) at the consumer's Terragrunt unit and pin the
exact version at the root.

Note: this module requires Terraform CLI. OpenTofu cannot install the
`equinix` provider from the registry (signature verification fails), and the
only workaround — manually installing the provider binary — is unsupported
and at the consumer's own risk.

## Secrets handling

Sink credentials are sensitive values: a sensitive variable cannot feed
`for_each`, and inlining them in `subscriptions` would write them to plan
output. They therefore live in `subscription_secrets`, keyed by the same
keys as `subscriptions`, and are merged in by the module. Never put them in
`sink.credential` / `sink.settings` directly.

On provider versions below 5.4.0 the upstream subscription resource does not
mark these fields sensitive; when using secrets, pin the provider to
`>= 5.4.0`.

## Update behavior

- Subscriptions: `enabled`, selectors, sink details (including secrets)
  update in place. Moving a subscription to another stream is an honest
  destroy + create (the resource key includes the stream key).
- Alert rules: fields update in place; moving to another stream is a
  destroy + create for the same reason.
- Attachments: `asset`, `asset_id` and the stream are create-only — any of
  them changing destroys and recreates the attachment. `metrics_enabled`
  updates in place.

## Safe destroy

A stream with attachments or subscriptions attached cannot be deleted until
they are gone; Terraform's reverse dependency order handles entries removed
in the same apply. Decommissioning gradually: remove the child entries
first and apply, then remove the stream. Renaming any map key destroys and
recreates the corresponding resource — treat keys as stable identifiers.

## Import

- `equinix_fabric_stream` ← `<uuid>`
- The child resources (`equinix_fabric_stream_subscription`,
  `equinix_fabric_stream_alert_rule` and
  `equinix_fabric_stream_attachment`) expose the framework passthrough
  importer too, but their refresh needs the parent `stream_id` in state
  (and, for attachments, `asset_id` and `asset`), which an import by ID does
  not populate. A plain `terraform import` of a child cannot refresh; manage
  brownfield children by re-creating them under this module.

## Example

```hcl
streams = {
  "fabric-telemetry" = {
    name        = "example-telemetry"
    description = "Connection telemetry to Splunk and Slack"
    type        = "TELEMETRY_STREAM"
    project = {
      project_id = "123456789012345"
    }
  }
}

subscriptions = {
  "splunk" = {
    stream_key  = "fabric-telemetry"
    name        = "example-splunk"
    description = "Splunk HEC sink"
    enabled     = true
    event_selector = {
      include = ["equinix.fabric.connection.*"]
    }
    sink = {
      type = "SPLUNK_HEC"
      uri  = "https://splunk.example.com:8088"
      settings = {
        event_index  = "fabric"
        metric_index = "fabric_metrics"
        source       = "Equinix"
      }
      credential = {
        type = "ACCESS_TOKEN"
      }
    }
  }
  "slack" = {
    stream_key  = "fabric-telemetry"
    name        = "example-slack"
    description = "Slack sink"
    enabled     = true
    sink = {
      type = "SLACK"
      uri  = "https://hooks.slack.example.com/services/x/y/z"
    }
  }
}

subscription_secrets = {
  "splunk" = {
    access_token = var.splunk_hec_token # sensitive, consumer-side
  }
}

alert_rules = {
  "bandwidth-tx" = {
    stream_key  = "fabric-telemetry"
    name        = "example-bandwidth-tx"
    description = "Bandwidth utilization alert"
    type        = "METRIC_ALERT"
    metric_selector = {
      include = ["equinix.fabric.connection.bandwidth_tx.usage"]
    }
    resource_selector = {
      include = ["*/connections/87654321-4321-4321-4321-210987654321"]
    }
    detection_method = {
      type               = "THRESHOLD"
      operand            = "ABOVE"
      window_size        = "5m"
      warning_threshold  = "80"
      critical_threshold = "95"
    }
  }
}

attachments = {
  "fcr-asset" = {
    stream_key      = "fabric-telemetry"
    asset           = "FCR"
    asset_id        = "87654321-4321-4321-4321-210987654321"
    metrics_enabled = true
  }
}
```

## Related modules

- `equinix/fabric_connection` — connection uuids are attachment assets.
- `equinix/fabric_cloud_router` — FCR uuids are attachment assets.
- `equinix/fabric_network` — network uuids are attachment assets.
