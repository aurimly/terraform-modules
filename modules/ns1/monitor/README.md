# ns1/monitor

Map-keyed module for NS1 monitoring jobs (provider resource
`ns1_monitoringjob`; the directory name `monitor` is shorter than the
resource name).

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `monitors` | `map(object)` | — | Map of monitoring jobs keyed by an arbitrary unique ID (the key is not the job name). |

### `monitors` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Free-form display name. |
| `job_type` | `string` | — | Job type (`ping`, `tcp`, `dns`, `http`, ...). ForceNew. |
| `regions` | `set(string)` | — | Region codes the job runs in (e.g. `lga`, `sjc`, `sin`). |
| `frequency` | `number` | — | Frequency in seconds at which the job runs in each region. |
| `config` | `map(string)` | — | Job configuration; keys/values depend on `job_type`. Boolean keys are passed as strings and read back in a key-specific form (`"1"` for `ssl`, `"true"` for `follow_redirect`, `ipv6`, `tls_skip_verify`, `tls_add_verify`) — see notes. Numbers as strings. |
| `active` | `bool` | `true` | Whether the job is active. |
| `rapid_recheck` | `bool` | `false` | Re-run quickly after an apparent state change to confirm before notifying. |
| `policy` | `string` | `"quorum"` | Global status policy from regional statuses: `all`, `one`, or `quorum`. |
| `mute` | `bool` | `false` | Turn off notifications for this job. |
| `notes` | `string` | — | Freeform notes included in notifications. |
| `notify_delay` | `number` | — | Seconds to wait after a failure before notifying. |
| `notify_repeat` | `number` | — | Seconds between repeat notifications of a failed job. |
| `notify_failback` | `bool` | `true` | Notify when the job returns to an up state. |
| `notify_regional` | `bool` | — | Also notify for regional failures (and failback). |
| `notify_list` | `string` | — | ID of a notification list for monitoring notifications. |
| `rules` | `list(object)` | `[]` | Ordered failure-condition rules. |

### `rules` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `key` | `string` | — | Job output key the rule acts on (e.g. `rtt`, `output`). |
| `comparison` | `string` | — | Comparison to perform on the output (e.g. `<`, `contains`). |
| `value` | `string` | — | Value to compare against. |

Valid `config` keys and `rules` keys/comparators depend on `job_type`;
discover them via the NS1 API `GET /v1/monitoring/jobtypes`.

## Outputs

`monitor_ids`, `monitor_job_types` — all keyed by monitor key.
`monitor_ids` values are the job IDs consumed as the `jobid` config value
of an `nsone_monitoring` datafeed (see `ns1/datafeed`).

## Operational notes

- `job_type` is ForceNew; changing it recreates the job.
- Boolean `config` values are written by the provider only when the value
  is `"1"` or `"true"`, and read back in a key-specific form: `ssl` reads
  back as `"1"`, while `follow_redirect`, `ipv6`, `tls_skip_verify` and
  `tls_add_verify` read back as `"true"`. Pass the form the key reads
  back as, set only true booleans, and omit false ones — a false value
  may show a diff on read-back.
- Numeric-looking `config` values are converted to integers by the
  provider.
- `notify_failback` defaults to `true`; notifications are sent when the
  job returns to an up state.
- To feed monitor results into NS1 answers, create a datasource of type
  `nsone_monitoring` plus a datafeed for each job (`ns1/datasource`,
  `ns1/datafeed`).

## Import

- `ns1_monitoringjob` ← `<job_id>` (e.g. `5a52e4b452d3b23aa8f1e42c`).

## Example

```hcl
monitors = {
  "tcp-443" = {
    name      = "origin-tcp-443"
    job_type  = "tcp"
    regions   = ["lga", "sjc", "sin"]
    frequency = 60
    config = {
      host = "origin.example.io"
      port = "443"
      ssl  = "1"
    }
  }
  "http-health" = {
    name        = "origin-http"
    job_type    = "http"
    regions     = ["lga", "sjc"]
    frequency   = 60
    policy      = "quorum"
    notify_list = "5555555555555555555555c"
    rules = [
      { key = "output", comparison = "contains", value = "200 OK" }
    ]
    config = {
      url             = "https://origin.example.io/health"
      follow_redirect = "true"
    }
  }
}
```
