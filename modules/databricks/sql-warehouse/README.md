# databricks/sql-warehouse

Map-keyed module for Databricks SQL warehouses (`databricks_sql_endpoint`).
Each entry creates one warehouse with its cluster size, scaling bounds, tags,
and channel.

Requires the `databricks` provider (`databricks/databricks`) version 1.141.0 or
newer: `REALTIME` warehouses, the `5X-Large` cluster size, and the 40-cluster
cap all land in that release; 1.90.0 and earlier stop at `4X-Large` and 30
clusters. This resource works with a **workspace-level provider only**.

## Destroy semantics

- Removing a warehouse deletes it and stops its running queries. There is no
  in-place "keep the warehouse but remove from state" mode; remove the entry
  from `warehouses` only when you mean to delete it.
- `REALTIME` is terminal: a warehouse cannot be changed to or from `REALTIME`.
  Recreate it instead.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `warehouses` | `map(object)` | `{}` | Warehouses keyed by an arbitrary unique ID. |

Plan-time validation: map keys and names are non-empty; names are unique
case-insensitively; `cluster_size` is one of the ten documented sizes
(case-insensitive, canonicalized); `min_num_clusters` and `max_num_clusters`
are whole numbers 1–40 and the effective minimum does not exceed the effective
maximum (omitted counts default to 1); `auto_stop_mins` is a non-negative whole
number; `warehouse_type` is `PRO`, `CLASSIC` or `REALTIME`; spot policy is
`COST_OPTIMIZED` or `RELIABILITY_OPTIMIZED`; channel is
`CHANNEL_NAME_CURRENT` or `CHANNEL_NAME_PREVIEW`; tag keys are non-empty.
`REALTIME` additionally requires counts of 1, Photon and serverless enabled,
`COST_OPTIMIZED` when the spot policy is set, and auto-stop 0 or at least 5
minutes. An explicit `CLASSIC` with `enable_serverless_compute = true` is
rejected.

### `warehouses` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Warehouse name. Required, unique. |
| `cluster_size` | `string` | — | `2X-Small`, `X-Small`, `Small`, `Medium`, `Large`, `X-Large`, `2X-Large`, `3X-Large`, `4X-Large` or `5X-Large`. Case-insensitive. |
| `min_num_clusters` | `number` | `null` | Minimum clusters; provider/API default 1. |
| `max_num_clusters` | `number` | `null` | Maximum clusters; provider default 1, cap 40. |
| `auto_stop_mins` | `number` | `null` | Idle minutes before stop. Provider default 120 for PRO/CLASSIC, 10 for REALTIME. `0` disables auto-stop. |
| `enable_photon` | `bool` | `null` | Photon execution. Provider default true; must be true for REALTIME. |
| `enable_serverless_compute` | `bool` | `null` | Serverless compute. Set explicitly: workspace-dependent defaults exist. REALTIME defaults and must stay true. |
| `warehouse_type` | `string` | `null` | `PRO`, `CLASSIC` or `REALTIME`. Omitted means PRO when serverless, otherwise CLASSIC. |
| `spot_instance_policy` | `string` | `null` | `COST_OPTIMIZED` (provider default) or `RELIABILITY_OPTIMIZED`; REALTIME accepts only `COST_OPTIMIZED` when set. |
| `channel` | `string` | `null` | `CHANNEL_NAME_CURRENT` (provider default) or `CHANNEL_NAME_PREVIEW`. |
| `tags` | `map(string)` | `{}` | Custom tags, emitted in sorted key order. |
| `no_wait` | `bool` | `null` | Skip waiting for RUNNING after create. No effect for REALTIME, which is created stopped. |

## Outputs

| Name | Description |
|---|---|
| `warehouse_ids` | Map of warehouse key => endpoint ID. |
| `jdbc_urls` | Map of warehouse key => JDBC URL. |
| `odbc_params` | Map of warehouse key => first ODBC params object (`hostname`, `path`, `port`, `protocol`) or null. |
| `warehouse_states` | Map of warehouse key => current state. |

## Example

```hcl
warehouses = {
  "analytics" = {
    name                      = "analytics"
    cluster_size              = "Small"
    max_num_clusters          = 4
    auto_stop_mins            = 30
    enable_serverless_compute = true
    warehouse_type            = "PRO"
    channel                   = "CHANNEL_NAME_CURRENT"
    tags                      = { team = "analytics", env = "prod" }
    no_wait                   = true
  }
}
```

## Import

| Resource | ID |
|---|---|
| `databricks_sql_endpoint` | `<endpoint-id>` |

## Notes

- `max_dbu` and `statement_timeout` are not exposed; use the Databricks API or
  a direct resource when you need them.
- Warehouse permissions (`databricks_permissions`, `databricks_sql_access`)
  are out of scope. Grant access separately.
- Provisioning a PRO/CLASSIC warehouse can take 10–20 minutes; `no_wait`
  shortens the Terraform apply but leaves startup asynchronous. REALTIME
  warehouses are created stopped regardless.
- `REALTIME` cannot be selected as a change from another type; plan a
  replacement.
- Warehouse names are unique in a workspace. An existing name fails at apply,
  not at plan. Map keys must be known at plan; explicit null elements are
  outside the contract.
