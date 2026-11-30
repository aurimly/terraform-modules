# akamai/cp-codes

Map-keyed module for Akamai CP codes (`akamai_cp_code`): traffic-tracking
codes created under a contract, group, and product — the prerequisite for
creating properties (`akamai/property`).

Researched against provider 12.x source; the `required_providers` floor
stays the repo-wide akamai `>= 12.0.0`.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `cp_codes` | `map(object)` | — | CP codes, keyed by an arbitrary unique ID. |

### `cp_codes` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | CP code name. Not blank. When creating a new one, the API rejects commas, underscores, quotes, and `^` `#` `%`. |
| `contract_id` | `string` | — | Contract ID (`ctr_` prefix accepted). Immutable after creation. |
| `group_id` | `string` | — | Group ID (`grp_` prefix accepted). Immutable after creation. |
| `product_id` | `string` | — | Product ID (`prd_` prefix accepted), e.g. `prd_SPM`. Must exist under the contract. Immutable after creation. |

## Outputs

| Name | Description |
|---|---|
| `cp_code_ids` | CP code IDs, keyed by key, as stored in state (numeric, the `cpc_` prefix trimmed — prefix it back to `cpc_<id>` where a prefixed ID is expected). |

## Provider

This module only declares `required_providers` (`akamai/akamai`, floor
`>= 12.0.0`), never a `provider {}` block. Configure the provider
(`.edgerc` credentials) at the consumer's Terragrunt unit and pin the exact
version at the root.

## Behavior notes

- **CP codes cannot be deleted.** Destroy drops the state entry only; the
  code stays on the platform. This mirrors the provider's no-op delete, and
  the resource carries `lifecycle { prevent_destroy = true }` on top.
- **Reuse on create**: if a CP code with the same `name` already exists
  under the same contract and group, the provider reuses it with a warning
  instead of creating. Mind the product mismatch: `product_id` is
  immutable, and the reused code's product comes from the platform — if it
  differs from the configured `product_id`, the creating apply can fail its
  post-apply consistency check and later plans keep proposing a `product_id`
  change that apply then rejects. Prefer a distinct name, or confirm the
  existing code's product before configuring it.
- **Immutables**: `contract_id`, `group_id`, and `product_id` cannot change
  after creation; the provider rejects the update. `name` is updatable.
- Import: `{cp_code_id},{contract_id},{group_id}` (the product is read
  back from the platform).

## Example

```hcl
module "cp_codes" {
  source = "git::ssh://git@github.com/example/terraform-modules.git//modules/akamai/cp-codes?ref=v2.75.0"

  cp_codes = {
    "web" = {
      name        = "web.example"
      contract_id = "ctr_C-0N7RAC7"
      group_id    = "grp_12345"
      product_id  = "prd_SPM"
    }
    "media" = {
      name        = "media.example"
      contract_id = "ctr_C-0N7RAC7"
      group_id    = "grp_12345"
      product_id  = "prd_Adaptive_Media_Delivery"
    }
  }
}
```
