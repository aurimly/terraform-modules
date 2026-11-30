# cloudflare/zero-trust-list

Map-keyed module for Cloudflare Zero Trust lists at account level: the
SERIAL/URL/DOMAIN/EMAIL/IP/CATEGORY/LOCATION/DEVICE/AAGUID lists that Gateway
policies match on (`$<LIST_UUID>` in wirefilter expressions) and Access
conditions reference by ID (`ip_list`, `email_list`).

Researched against provider 5.29.0; the `required_providers` floor stays the
repo-wide `>= 5.0.0`, but the `CATEGORY`, `LOCATION`, and `DEVICE` list types
arrived in provider 5.15.0 — consumers far below that cannot use them.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `account_id` | `string` | — | Cloudflare account ID. |
| `lists` | `map(object)` | — | Lists, keyed by an arbitrary unique ID. |

### `lists` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | List name. Must be unique in the account. |
| `type` | `string` | — | `SERIAL`, `URL`, `DOMAIN`, `EMAIL`, `IP`, `CATEGORY`, `LOCATION`, `DEVICE`, or `AAGUID`. Fixed at creation; changing it replaces the list. |
| `description` | `string` | `null` | List description. |
| `items` | `set(object)` | `null` | List values: `value` (required — the module tightens this from the schema's optional, since a valueless item is useless), `description` (optional). An empty/unset block creates the list shell for later population. |

## Outputs

| Name | Description |
|---|---|
| `list_ids` | List IDs, keyed by key — interpolate as `$<UUID>` into Gateway `traffic` expressions or set `id` in Access `ip_list`/`email_list` conditions. |
| `list_item_counts` | Item counts, keyed by key. |

## Provider

This module only declares `required_providers` (`cloudflare/cloudflare`, floor
`>= 5.0.0`), never a `provider {}` block. Configure the provider (API token
with Zero Trust Write) at the consumer's Terragrunt unit and pin the exact
version at the root.

## Import

```shell
$ terraform import 'module.lists.cloudflare_zero_trust_list.list["corporate-domains"]' '<account_id>/<list_id>'
```

## Safe destroy

`account_id` and `type` force replacement; `name`, `description`, and `items`
update in place. Renaming a map key always destroys and recreates the list
(the key is module-side identity, not an API attribute). Gateway policies and
Access conditions referencing the old ID keep pointing at a deleted UUID until
rewired to the new `list_ids` output — treat keys, names, and types as stable.

## Example (IP allowlist + domain blocklist)

```hcl
module "lists" {
  source = "git::ssh://git@github.com/example/terraform-modules.git//modules/cloudflare/zero-trust-list?ref=v2.72.0"

  account_id = var.cloudflare_account_id

  lists = {
    "corp-ips" = {
      name        = "Corporate egress IPs"
      type        = "IP"
      description = "Office and VPN egress ranges"
      items = [
        { value = "203.0.113.0/24", description = "Amsterdam office" },
        { value = "198.51.100.7", description = "VPN gateway" },
      ]
    }
    "blocked-domains" = {
      name   = "Blocked gambling domains"
      type   = "DOMAIN"
      items  = [{ value = "example-gambling.example" }]
    }
  }
}
```
