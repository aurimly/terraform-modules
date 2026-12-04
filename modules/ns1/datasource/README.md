# ns1/datasource

Map-keyed module for NS1 data sources (the inputs that feed NS1 filter
chains).

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `datasources` | `map(object)` | — | Map of data sources keyed by an arbitrary unique ID. |

### `datasources` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Free-form name of the data source. |
| `sourcetype` | `string` | — | Data source type (e.g. `nsone_v1`, `nsone_monitoring`). ForceNew. Valid types are listed by the NS1 API `GET /v1/data/sourcetypes`. |
| `config` | `map(string)` | `{}` | Data source configuration, determined by `sourcetype` (see the `config` spec in `GET /v1/data/sourcetypes`). |

## Outputs

`datasource_ids` — keyed by datasource key. These IDs are the
`source_id` values a datafeed consumes (see `ns1/datafeed`).

## Operational notes

- `sourcetype` is ForceNew; changing it recreates the data source.
- `config` shape depends on `sourcetype`. Secrets (e.g. feed passwords)
  belong in the consumer's own secret handling, not in tracked code.
- Map keys are resource addresses: pick stable keys, changing a key
  recreates the data source.

## Import

- `ns1_datasource` ← `<datasource_id>`.

## Example

```hcl
datasources = {
  "legacy-feed" = {
    name       = "upstream-feed"
    sourcetype = "nsone_v1"
  }
  "monitoring" = {
    name       = "monitoring-jobs"
    sourcetype = "nsone_monitoring"
  }
}
```
