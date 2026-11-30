# cloudflare/zero-trust-gateway-policy

Map-keyed module for Cloudflare Zero Trust Gateway (WARP) policies: DNS,
HTTP, network (L4), resolver and egress rules, with wirefilter matching on
traffic, identity, and device posture.

Researched against provider 5.29.0; the `required_providers` floor stays the
repo-wide `>= 5.0.0`, but `rule_settings.forensic_copy` arrived in provider
5.15.0 and `delete_headers` in 5.23.0 — consumers far below those cannot set
them.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `account_id` | `string` | — | Cloudflare account ID. |
| `policies` | `map(object)` | — | Policies, keyed by an arbitrary unique ID. |

### `policies` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Rule name. |
| `action` | `string` | — | `on`, `off`, `allow`, `block`, `scan`, `noscan`, `safesearch`, `ytrestricted`, `isolate`, `noisolate`, `override`, `l4_override`, `egress`, `resolve`, `quarantine`, `redirect`, or `forward`. |
| `description` | `string` | `null` | Rule description. |
| `precedence` | `number` | computed | Evaluation order; lower runs first. When unset the API assigns one. |
| `enabled` | `bool` | `true` | Set `false` to disable the rule. Must be explicit in the module default: the provider treats an unset value as `false`, which would silently create the rule switched off. |
| `filters` | `list(string)` | `null` | At most one of `dns`, `http`, `l4`, `dns_resolver`, or `egress` — the rule's protocol/layer. |
| `traffic` | `string` | `null` | Wirefilter traffic expression, e.g. `any(dns.domains[*] == "example.com")`. The API formats and sanitizes expressions before storing them; use API-returned values to prevent drift. |
| `identity` | `string` | `null` | Wirefilter identity expression. |
| `device_posture` | `string` | `null` | Wirefilter device posture expression. |
| `expiration` | `object` | `null` | DNS policy expiry: `expires_at` (required, RFC 3339), `duration` (minutes). Takes precedence over `schedule`. |
| `schedule` | `object` | `null` | Weekly schedule: `time_zone` plus per-day interval strings `mon`..`sun` (e.g. `00:00-24:00`). DNS and `dns_resolver` policies only. |
| `rule_settings` | `object` | `null` | Action settings — see the table below. |

### `rule_settings` fields

A single object; **set only the fields the rule's filter/action allows** (the
API validates per type, and unsupported fields cause drift or errors):

| Field | Applies to |
|---|---|
| `add_headers`, `set_headers` | `http` `allow` |
| `delete_headers` | `http` `allow` |
| `biso_admin_controls` | `http` `isolate` (v1/v2 controls differ — `version` defaults to v1; see provider docs) |
| `block_page` | `http` `block` |
| `block_page_enabled` | `dns` `block` |
| `block_reason` | `dns`/`l4`/`http` `block` |
| `check_session` | `l4`/`http` `allow` |
| `dns_resolvers` | `dns_resolver` `resolve` |
| `egress` | `egress` rules |
| `forensic_copy` | `http` |
| `forward` | `http` `forward` |
| `ignore_cname_category_matches` | `dns`/`dns_resolver` |
| `insecure_disable_dnssec_validation` | `dns` |
| `ip_categories`, `ip_indicator_feeds` | `dns`/`dns_resolver` |
| `l4override` | `l4` `l4_override` |
| `notification_settings` | any `block` |
| `override_host`, `override_ips` | `dns` `override` |
| `payload_log` | `http` |
| `quarantine` | `http` |
| `redirect` | `http` `redirect` |
| `resolve_dns_internally`, `resolve_dns_through_cloudflare` | `dns_resolver` `resolve` |
| `untrusted_cert` | `http` `allow` |
| `allow_child_bypass`, `bypass_parent_rule` | MSP parent/child accounts |

## Outputs

| Name | Description |
|---|---|
| `policy_ids` | Policy IDs, keyed by key. |

## Provider

This module only declares `required_providers` (`cloudflare/cloudflare`, floor
`>= 5.0.0`), never a `provider {}` block. Configure the provider (API token
with Zero Trust Write) at the consumer's Terragrunt unit and pin the exact
version at the root.

## Import

```shell
$ terraform import 'module.policies.cloudflare_zero_trust_gateway_policy.policy["block-malware"]' '<account_id>/<rule_id>'
```

## Safe destroy

`account_id` forces replacement; everything else — including `name` and
`filters` — updates in place on provider 5.29.0. Renaming a map key always
destroys and recreates the rule (the key is module-side identity): in between,
matching traffic falls through to the next rule in precedence order.

## Drift notes

- `traffic`, `identity`, and `device_posture` are wirefilter expressions; the
  API formats and sanitizes them before storing. Use API-returned values in
  your configuration to prevent churn on every plan.
- `schedule` day strings come back in a formatted version; unformatted values
  can drift.

## Example (DNS block + HTTP allow with headers)

```hcl
module "gateway_policies" {
  source = "git::ssh://git@github.com/example/terraform-modules.git//modules/cloudflare/zero-trust-gateway-policy?ref=v2.72.0"

  account_id = var.cloudflare_account_id

  policies = {
    "dns-block-malware" = {
      name       = "Block security categories"
      action     = "block"
      filters    = ["dns"]
      traffic    = "any(dns.security_category[*] in {68})"
      rule_settings = {
        block_page_enabled = true
        block_reason       = "Blocked by security policy"
        notification_settings = {
          enabled = true
          msg     = "Contact IT if you need this domain"
        }
      }
    }
    "http-add-header" = {
      name    = "Mark internal apps"
      action  = "allow"
      filters = ["http"]
      traffic = "any(http.request.domains[*] == \"app.example.com\")"
      rule_settings = {
        add_headers = {
          "X-Forwarded-By" = ["gateway"]
        }
      }
    }
  }
}
```
