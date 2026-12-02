# akamai/edgeworkers

Map-keyed module for Akamai EdgeWorkers and EdgeKV: EdgeWorkers
(`akamai_edgeworker` with an optional per-edgeworker activation,
`akamai_edgeworkers_activation`) plus the EdgeKV namespaces
(`akamai_edgekv`) and group item sets (`akamai_edgekv_group_items`) that
EdgeWorker code reads from — EdgeKV ships in the same provider
subprovider and is consumed only from EdgeWorker code, so both live
here.

Researched against provider 12.x source; the `required_providers` floor
stays the repo-wide akamai `>= 12.0.0`.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `edgeworkers` | `map(object)` | — | EdgeWorkers, keyed by an arbitrary unique ID, each with an optional `activation`. |
| `edgekv_namespaces` | `map(object)` | — | EdgeKV namespaces, keyed by an arbitrary unique ID. |
| `edgekv_groups` | `map(object)` | — | EdgeKV group item sets, keyed by an arbitrary unique ID. |

### `edgeworkers` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | EdgeWorker name; unique. Also the reference the property rule tree's edgeWorkers behavior uses. |
| `group_id` | `string` | — | Group ID (`grp_` prefix accepted); you need edit privileges on the group. |
| `resource_tier_id` | `number` | — | Resource tier (e.g. 100 for the basic tier). Immutable after creation. |
| `local_bundle` | `string` | `null` | Path to a consumer-built `.tgz` code bundle. Omit it to let the provider fall back to `EW_DEFAULT_BUNDLE_URL` and then the hello-world bundle. Bundle changes upload a new version. |
| `activation` | `object` | `null` | Optional activation — see below. Absent ⇒ no activation resource for the entry. |

### `activation` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `network` | `string` | — | `STAGING` or `PRODUCTION` (uppercase — EdgeWorkers uses the API's casing; EdgeKV below is lowercase). |
| `note` | `string` | `null` | Activation note. |
| `auto_pin` | `bool` | `null` | Keep the EdgeWorker pinned to the activated version on property redeploys. |

### `edgekv_namespaces` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `namespace_name` | `string` | — | 1–32 characters (validated); the name EdgeWorker code addresses the namespace by. |
| `network` | `string` | — | `staging` or `production` (lowercase — EdgeKV uses the API's casing). |
| `retention_in_seconds` | `number` | — | 0 (API default applies) or 86400–315360000 (validated). |
| `group_id` | `number` | — | Numeric group ID (unlike the edgeworkers `group_id`, which takes `grp_` strings). Immutable after creation. |
| `geo_location` | `string` | `null` | `US` (valid on both networks, the default) or `EU`/`JP`/`GLOBAL` on production only (validated). |

### `edgekv_groups` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `namespace_key` | `string` | — | Key of `edgekv_namespaces` (validated). The reference wires group items to resolve after — and destroy before — the namespace. |
| `network` | `string` | — | `staging` or `production`; must match the namespace's network (validated). |
| `group_name` | `string` | — | Group name inside the namespace. |
| `items` | `map(string)` | — | Key => value items to write (values up to 2 KB, enforced by the API). |

## Outputs

| Name | Description |
|---|---|
| `edgeworker_ids` | EdgeWorker IDs, keyed by key. |
| `edgeworker_versions` | Latest uploaded version per key — the version a configured activation points at. |
| `activation_ids` | Activation id for entries with an activation, keyed by key (activation status is read consumer-side through the provider's EdgeWorkers activation data sources). |
| `edgekv_namespaces` | EdgeKV namespace names, keyed by key. |
| `edgekv_group_item_counts` | Items written per group item set, keyed by key. |

## Provider

This module only declares `required_providers` (`akamai/akamai`, floor
`>= 12.0.0`), never a `provider {}` block. Configure the provider
(`.edgerc` credentials) at the consumer's Terragrunt unit and pin the
exact version at the root.

## Behavior notes

- **Bundling**: the `.tgz` bundle is consumer-built — this module
  uploads it, it does not construct it. Changing `local_bundle` uploads
  a new version; a configured activation follows the latest version
  automatically (the activation resource's `version` is wired to the
  edgeworker's current version) — updating a bundle re-activates on the
  configured network.
- **Pairing**: attach an EdgeWorker to a delivery config through the
  edgeWorkers behavior in the property rule tree (`akamai/property`),
  referencing the EdgeWorker by name.
- **Casing**: EdgeWorkers activation networks are uppercase
  (`STAGING`/`PRODUCTION`); EdgeKV networks are lowercase
  (`staging`/`production`) — each follows its API's casing.
- **EdgeKV `group_id`**: the provider warns it is accepted but not used
  by the current EdgeKV API ("required to support the next EdgeKV API
  release") — set it anyway; it will become meaningful.
- **EdgeKV destroy ordering**: the module resolves
  `group_items.namespace_name` from the namespace resource, so group
  items destroy before their namespace (the API does not order this —
  a namespace delete waits up to ~20 minutes for empty groups and then
  fails). Empty a group (remove its item set) before removing the
  namespace. A typo'd `namespace_key` surfaces as Terraform's
  invalid-index error on the namespace reference (the precondition
  below it cannot render first) — the message names the offending key.
- **Safe destroy**: edgeworkers and EdgeKV namespaces carry
  `lifecycle { prevent_destroy = true }` — destroy (including removing
  a map entry) is refused until you lift the guard. The activation
  resource is deliberately **not** guarded: destroying it deactivates.
  Deactivation as a managed state (activating on the other network,
  un-pinning) is not modelled.
- **Long applies**: activations wait until the status is active
  (provider default timeout); no `timeouts` override is exposed.
- Out of scope: bundle construction, EdgeKV data sources / item reads,
  `timeouts` overrides.

## Import

`akamai_edgeworker` ← edgeworker id (`terraform import ... '12345'`).
`akamai_edgeworkers_activation` ← `{edgeworker_id}:{network}` (append
`:auto_pin` when the activation was created with auto_pin).
`akamai_edgekv` ← `{namespace_name}:{network}`.
`akamai_edgekv_group_items` ← `{namespace_name}:{network}:{group_name}`.

## Example

```hcl
module "edgeworkers" {
  source = "git::ssh://git@github.com/example/terraform-modules.git//modules/akamai/edgeworkers?ref=v2.78.0"

  edgeworkers = {
    "ab-test" = {
      name             = "example-ab-test"
      group_id         = "grp_12345"
      resource_tier_id = 100
      local_bundle     = "${path.module}/ab-test.tgz"
      activation = {
        network = "STAGING"
        note    = "initial rollout"
      }
    }
  }
  edgekv_namespaces = {
    "ab-data" = {
      namespace_name       = "abdata"
      network              = "staging"
      retention_in_seconds = 86400
      group_id             = 12345
      geo_location         = "US"
    }
  }
  edgekv_groups = {
    "ab-variants" = {
      namespace_key = "ab-data"
      network       = "staging"
      group_name    = "variants"
      items = {
        "enabled" = "true"
      }
    }
  }
}
```
