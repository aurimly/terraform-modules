# databricks/cluster

Map-keyed module for Databricks clusters (`databricks_cluster`). Each entry
creates one cluster with fixed or autoscaling workers, one node-selection
shape, optional Unity Catalog security mode, policy defaults, tags and init
scripts.

Requires the `databricks` provider (`databricks/databricks`) version 1.52.0 or
newer (`no_wait`). This resource works with a **workspace-level provider only**.

## Destroy semantics

- Removing a cluster entry deletes the cluster; its driver and workers
  terminate. Tables and volumes managed by Unity Catalog survive, but anything
  written to cluster-local storage does not.
- Changing immutable cluster settings replaces the cluster. Databricks may
  reject some edits while a cluster is running; Terraform retries where the
  provider supports it.

## Node selection

Use exactly one shape, matching the provider's conflict rules:

1. **Node-based** — `node_type_id`, optional `driver_node_type_id`; no pools.
2. **Pool-based** — `instance_pool_id`, optional `driver_instance_pool_id`;
   no node-type fields. A driver pool requires a worker pool.
3. **Policy-based** — no node-type or pool fields; requires `policy_id` and
   `apply_policy_default_values = true` so the policy supplies the node type.

Setting node-type and pool fields together is rejected.

## Sizing

Set exactly one of:

- `num_workers` — a whole number `>= 0`. `0` is the classic single-node marker;
  pair it with the single-node Spark configuration
  (`spark.databricks.cluster.profile = "singleNode"`, `spark.master = "local[*, 4]"`)
  and the `ResourceClass = "SingleNode"` custom tag to get a true single-node
  cluster.
- `autoscale` — `min_workers >= 1`, whole number `max_workers > min_workers`.

Policy defaults cannot supply worker counts: the provider defaults
`num_workers` to 0 and force-sends it whenever autoscale is absent, so a policy
default would receive an explicit zero instead of being omitted.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `clusters` | `map(object)` | `{}` | Clusters keyed by an arbitrary unique ID. |

Plan-time validation: map keys, `cluster_name` and `spark_version` are
non-empty; exactly one sizing mode; worker counts are whole numbers and
autoscale bounds are valid; exactly one node-selection shape; `policy_id` is
non-blank when set; `autotermination_minutes` is 0 or 10–10000; `SINGLE_USER`
requires a non-blank `single_user_name` and a `single_user_name` is rejected
outside `SINGLE_USER`; `runtime_engine` is `PHOTON` or `STANDARD`; at most 10
init scripts of type `VOLUMES`, `WORKSPACE`, `S3`, `ABFSS` or `GCS` with
non-blank destinations; tag/conf/env keys are non-empty.

### `clusters` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `cluster_name` | `string` | — | Display name. Required, non-empty; not unique in Databricks. |
| `spark_version` | `string` | — | Databricks Runtime version. Required. |
| `node_type_id` | `string` | `null` | Worker node type for the node-based shape. |
| `driver_node_type_id` | `string` | `null` | Driver node type for the node-based shape; defaults to `node_type_id`. |
| `instance_pool_id` | `string` | `null` | Worker pool for the pool-based shape. |
| `driver_instance_pool_id` | `string` | `null` | Driver pool for the pool-based shape; omitted means the driver comes from `instance_pool_id`. |
| `num_workers` | `number` | `null` | Fixed workers, `>= 0`. Exactly one of this and `autoscale`. |
| `autoscale` | `object` | `null` | `{ min_workers, max_workers }`. Exactly one of this and `num_workers`. |
| `autotermination_minutes` | `number` | `null` | Idle minutes before terminate: 0 disables, otherwise 10–10000. Provider default 60. |
| `data_security_mode` | `string` | `null` | Security mode, normalized to uppercase. Unity Catalog requires `SINGLE_USER` or `USER_ISOLATION`; `SINGLE_USER` needs a non-blank `single_user_name`. |
| `single_user_name` | `string` | `null` | User for `SINGLE_USER`; rejected with other modes. Group names require `kind`, which is out of scope. |
| `runtime_engine` | `string` | `null` | `PHOTON` or `STANDARD`. |
| `policy_id` | `string` | `null` | Cluster policy ID. |
| `apply_policy_default_values` | `bool` | `null` | Apply policy defaults for missing attributes. Required with policy-only node selection. |
| `custom_tags` | `map(string)` | `{}` | Additional cloud resource tags. |
| `spark_conf` | `map(string)` | `{}` | Spark configuration properties. |
| `spark_env_vars` | `map(string)` | `{}` | Spark environment variables. |
| `init_scripts` | `list(object)` | `[]` | Ordered init scripts: `{ type = "VOLUMES" or "WORKSPACE" or "S3" or "ABFSS" or "GCS", destination = "..." }`. Max 10. |
| `no_wait` | `bool` | `null` | Do not wait for RUNNING after create. |

## Outputs

| Name | Description |
|---|---|
| `cluster_ids` | Map of cluster key => Databricks cluster ID. |
| `cluster_urls` | Map of cluster key => workspace URL. |
| `cluster_states` | Map of cluster key => current state. |

## Example

```hcl
clusters = {
  "etl" = {
    cluster_name            = "etl"
    spark_version           = "15.4.x-scala2.12"
    node_type_id            = "m5.xlarge"
    autoscale               = { min_workers = 1, max_workers = 4 }
    autotermination_minutes = 30
    data_security_mode      = "USER_ISOLATION"
    custom_tags             = { team = "data" }
    init_scripts = [
      { type = "VOLUMES", destination = "/Volumes/main/default/init/install.sh" }
    ]
  }
}
```

## Import

| Resource | ID |
|---|---|
| `databricks_cluster` | `<cluster-id>` |

## Notes

- Cloud-specific blocks (`aws_attributes`, `azure_attributes`,
  `gcp_attributes`), `instance_profile_arn`, `kind`, `is_single_node`,
  `cluster_log_conf`, libraries, Docker images and `FILE` init scripts are out
  of scope. A `FILE` script needs a custom image or a file present on every
  node; this module does not manage images.
- AAD-passthrough `LEGACY_PASSTHROUGH` single-user clusters are outside the
  `SINGLE_USER` validation; use a direct resource if you need them.
- Policy compliance is checked by the API. A policy-only cluster can still
  fail at apply if the policy does not define the node type or permits no
  matching shape.
- Clusters are compute, not storage. Removing one does not delete Unity
  Catalog tables or volumes.
- Map keys must be known at plan; explicit null map elements are outside the
  contract and surface as conversion errors.
