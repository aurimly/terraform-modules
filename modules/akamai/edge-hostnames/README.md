# akamai/edge-hostnames

Map-keyed module for Akamai edge hostnames (`akamai_edge_hostname`): the
`edgesuite.net` / `edgekey.net` / `akamaized.net` entries that property
hostnames point at. Pairs with `akamai/property` (traditional hostnames)
and `akamai/cp-codes` (traffic tracking).

Researched against provider 12.x source; the `required_providers` floor
stays the repo-wide akamai `>= 12.0.0`.

Edge hostname types:

| Type | Suffix | Certificate |
|---|---|---|
| Standard TLS | `.edgesuite.net` | Akamai-managed |
| Enhanced TLS | `.edgekey.net` | CPS-managed — `certificate` (CPS enrollment ID) required |
| Shared Cert | `.akamaized.net` | Shared, prefix 4–63 chars |

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `edge_hostnames` | `map(object)` | — | Edge hostnames, keyed by an arbitrary unique ID. |

### `edge_hostnames` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `edge_hostname` | `string` | — | Full edge hostname (`www.example.com.edgesuite.net`) or a bare prefix (`www.example.com`, stored with `.edgesuite.net` appended). Case-insensitive to the provider. |
| `contract_id` | `string` | — | Contract ID (`ctr_` prefix accepted). |
| `group_id` | `string` | — | Group ID (`grp_` prefix accepted). |
| `product_id` | `string` | — | Product ID (`prd_` prefix accepted), e.g. `prd_SPM`. Required for creation. |
| `ip_behavior` | `string` | — | `IPV4`, `IPV6_PERFORMANCE`, or `IPV6_COMPLIANCE`, spelled as the API returns them. Updatable. |
| `ttl` | `number` | null | Seconds the edge hostname stays assigned to a map/target; product default when unset. Updatable. |
| `status_update_email` | `list(string)` | null | Change-notification emails sent with edge hostname update and delete requests. |
| `certificate` | `number` | null | CPS enrollment ID — required for `.edgekey.net`. Immutable (forces replacement). |
| `use_cases` | `string` | null | JSON-encoded list of Akamai use-case presets (traffic characterization). Immutable (forces replacement), semantically diffed by the provider. |
| `https_service_binding` | `string` | null | `H2`, `H3`, or `H2_AND_H3`. Updatable. |

## Outputs

| Name | Description |
|---|---|
| `edge_hostname_ids` | Edge hostname IDs (`ehn_`-prefixed), keyed by key. |
| `edge_hostname_domains` | Full domains as stored by the provider, keyed by key — a bare prefix comes back with `.edgesuite.net` appended. |

## Provider

This module only declares `required_providers` (`akamai/akamai`, floor
`>= 12.0.0`), never a `provider {}` block. Configure the provider
(`.edgerc` credentials) at the consumer's Terragrunt unit and pin the exact
version at the root.

## Behavior notes

- **Updatable in place**: only `ttl`, `ip_behavior`, and
  `https_service_binding`. Changing `edge_hostname`, `certificate`, or
  `use_cases` forces replacement; `product_id` cannot change at all.
- **Domain prefix rules** (API-enforced at create): for `.akamaized.net`,
  the prefix is 4–63 characters, letters/digits/hyphens, starting and
  ending with a letter or digit. For other suffixes, 1–63 characters,
  letters/digits/dots/hyphens, starting with a letter or digit and ending
  with a letter, digit, or dot; a hyphen can't start or end the prefix.
- **Duplicates are rejected** at create with the same contract and group —
  the API returns an error rather than reusing the hostname.
- Creation polls until the edge hostname is visible on the platform
  (provider default timeout 3h); TTL changes wait for HAPI propagation.
- **Guarded deletes**: the resource carries `lifecycle { prevent_destroy =
  true }` — deletion is a real platform delete. Deliberate removal requires
  flipping the flag.
- Import:
  `{edge_hostname_id},{contract_id},{group_id}[,{product_id}[,{certificate}]]`.

## Example

```hcl
module "edge_hostnames" {
  source = "git::ssh://git@github.com/example/terraform-modules.git//modules/akamai/edge-hostnames?ref=v2.75.0"

  edge_hostnames = {
    "web" = {
      edge_hostname = "www.example.com.edgesuite.net"
      contract_id   = "ctr_C-0N7RAC7"
      group_id      = "grp_12345"
      product_id    = "prd_SPM"
      ip_behavior   = "IPV4"
      ttl           = 300
    }
    "secure" = {
      edge_hostname         = "secure.example.com.edgekey.net"
      contract_id           = "ctr_C-0N7RAC7"
      group_id              = "grp_12345"
      product_id            = "prd_Fresa"
      ip_behavior           = "IPV6_PERFORMANCE"
      certificate           = 12345
      https_service_binding = "H2"
    }
  }
}
```
