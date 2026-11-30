# cloudflare/api-tokens

Map-keyed module for Cloudflare API tokens: per-token policies (effect,
permission groups, resource scopes), optional IP conditions, activation and
expiry windows.

Researched against provider 5.29.0; the `required_providers` floor stays the
repo-wide `>= 5.0.0`, but the policy shape here follows the provider 5.13.0
schema update — policy resource values must be wrapped in `jsonencode()`,
which this module does in-module — so consumers below 5.13.0 cannot use it.

This module creates **user tokens** (`/user/tokens`). Account-owned tokens
are a different resource (`cloudflare_account_token`) and out of scope.
Permission group IDs differ between user tokens and account-owned tokens —
look up the user-token groups with `cloudflare_api_token_permission_groups_list`
(`.result`).

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `tokens` | `map(object)` | — | Tokens, keyed by an arbitrary unique ID. |

### `tokens` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Token name; must be unique per user/account. |
| `status` | `string` | `active` (API) | `active`, `disabled`, or `expired`. |
| `expires_on` | `string` | `null` | RFC 3339 instant after which the token is not accepted, e.g. `2027-10-01T00:00:00Z`. |
| `not_before` | `string` | `null` | RFC 3339 instant before which the token is not accepted. |
| `condition` | `object` | `null` | Client IP condition — see below. |
| `policies` | `list(object)` | — | Access policies — see below. |

### `condition` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `request_ip.in` | `list(string)` | `null` | IPv4/IPv6 CIDRs the token may be used from. |
| `request_ip.not_in` | `list(string)` | `null` | CIDRs the token must not come from. |

### `policies` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `effect` | `string` | — | `allow` or `deny`. |
| `permission_groups` | `list(string)` | — | Permission group IDs to grant under the policy. |
| `resources` | `map(string)` | — | Scope URN → `"*"`. Zone scoping is flat: `"com.cloudflare.api.account.zone.<zone_id>" = "*"` or the all-zones wildcard `"com.cloudflare.api.account.zone.*" = "*"`. Per-account nested scoping (the API's nested variant) passes the inner scope map as an inline JSON string: `"com.cloudflare.api.account.<account_id>" = jsonencode({ "com.cloudflare.api.account.zone.<zone_id>" = "*" })` — the module decodes `{`-prefixed values before encoding the final JSON. Also available: `com.cloudflare.api.user` and `com.cloudflare.edge.r2.bucket` URNs. |

## Outputs

| Name | Description |
|---|---|
| `token_ids` | Token IDs, keyed by key. |
| `token_values` | Token values (sensitive), keyed by key. Returned once at creation; Terraform state holds the value from then on. Treat as write-once — rotate by replacing the token — and route the value into a secret manager rather than reading it out ad hoc. The calling credentials need API Tokens Write permission. |

## Provider

This module only declares `required_providers` (`cloudflare/cloudflare`, floor
`>= 5.0.0`), never a `provider {}` block. Configure the provider (API token
with API Tokens Write) at the consumer's Terragrunt unit and pin the exact
version at the root.

## Import

```shell
$ terraform import 'module.api_tokens.cloudflare_api_token.token["ci-deploy"]' '<token_id>'
```

## Token values and rotation

The token value is shown once, at creation; the API never returns it on a
read. Terraform keeps it in state, so `token_values` works for the
create-only delivery path (e.g. wiring into a secrets manager). Rotation is
a replacement: change the token definition enough to force replacement (or
rename the map key) and re-store the new value. If state is lost, the
module cannot recover the value — the token must be rolled.

## Example

```hcl
data "cloudflare_api_token_permission_groups_list" "user" {}

module "api_tokens" {
  source = "git::ssh://git@github.com/example/terraform-modules.git//modules/cloudflare/api-tokens?ref=v2.74.0"

  tokens = {
    "ci-deploy" = {
      name       = "CI deploy"
      expires_on = "2027-10-01T00:00:00Z"
      condition = {
        request_ip = {
          in = ["203.0.113.0/24"]
        }
      }
      policies = [
        {
          effect            = "allow"
          permission_groups = [for g in data.cloudflare_api_token_permission_groups_list.user.result : g.id if g.name == "Workers Scripts Write"]
          resources = {
            "com.cloudflare.api.account.<account_id>" = "*"
          }
        },
      ]
    }
    "dns-only" = {
      name     = "DNS editor"
      policies = [
        {
          effect            = "allow"
          permission_groups = [for g in data.cloudflare_api_token_permission_groups_list.user.result : g.id if g.name == "Zone DNS Write"]
          resources = {
            "com.cloudflare.api.account.<account_id>" = jsonencode({ "com.cloudflare.api.account.zone.*" = "*" })
          }
        },
      ]
    }
  }
}
```
