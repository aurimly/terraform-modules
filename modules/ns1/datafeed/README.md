# ns1/datafeed

Map-keyed module for NS1 data feeds (per-feed inputs attached to a data
source).

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `datafeeds` | `map(object)` | — | Map of data feeds keyed by an arbitrary unique ID. |

### `datafeeds` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `source_id` | `string` | — | ID of the data source this feed connects to. ForceNew. Passed by the consumer (e.g. `dependency.datasource.outputs.datasource_ids["key"]`); not resolved in-module. |
| `name` | `string` | — | Free-form name of the data feed. |
| `config` | `map(string)` | `{}` | Feed configuration, matching the `feed_config` spec in the NS1 API `GET /v1/data/sourcetypes`. |

## Outputs

`datafeed_ids` — keyed by datafeed key. Values are the provider feed
IDs; the import ID is `<datasource_id>/<datafeed_id>` (see below).

## Operational notes

- `source_id` is ForceNew; changing it recreates the feed.
- `config` depends on the source type: `label` for `nsone_v1` feeds;
  `jobid` is required for `nsone_monitoring` feeds, taken from the
  monitor module's `monitor_ids` output.
- The provider converts `test_id` and `check_id` values to integers and
  `fail_on_warning` and `fail_on_no_data` values to booleans. Pass them
  as strings.
- Map keys are resource addresses: pick stable keys, changing a key
  recreates the feed.

## Import

- `ns1_datafeed` ← `<datasource_id>/<datafeed_id>`.

## Example

Wire datasources and monitoring jobs in with Terragrunt dependencies:

```hcl
inputs = {
  datafeeds = {
    "upstream-label" = {
      source_id = dependency.datasource.outputs.datasource_ids["legacy-feed"]
      name      = "upstream-feed-primary"
      config = {
        label = "primary"
      }
    }
    "job-443" = {
      source_id = dependency.datasource.outputs.datasource_ids["monitoring"]
      name      = "tcp-443-monitor"
      config = {
        jobid = dependency.monitor.outputs.monitor_ids["tcp-443"]
      }
    }
  }
}
```
