# cloudflare/web-analytics

Map-keyed module for Cloudflare Web Analytics sites. Each entry creates
one `cloudflare_web_analytics_site` in the account resolved from the
entry's `account_id` or the module-level fallback. A site targets either
a proxied (orange-clouded) zone with `zone_tag`, or a gray-clouded
hostname with `host` — never both.

Researched and tested against provider 5.30.0; the `required_providers`
floor is `>= 5.30.0` because the earliest v5 releases omit `enabled` and
`lite`.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `account_id` | `string` | `""` | Fallback account ID for sites that omit `account_id`. |
| `sites` | `map(object)` | `{}` | Map of sites keyed by an arbitrary unique ID. |

Plan-time validation: `auto_install` must be set explicitly (non-null),
per-site `account_id` must not be blank when set, `enabled` is accepted
only with `auto_install = true`, and exactly one of `zone_tag` or `host`
must be set and non-empty — omit the other (it must be `null`). A missing
`account_id` on both levels fails the lifecycle precondition with a keyed
message.

### `sites` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `account_id` | `string` | `null` | Account for this site; falls back to the module-level `account_id` when omitted. Changing it replaces the site. |
| `zone_tag` | `string` | `null` | Zone ID for a proxied (orange-clouded) site. Exactly one of `zone_tag` or `host` is required. |
| `host` | `string` | `null` | Hostname for a gray-clouded site. Exactly one of `zone_tag` or `host` is required. |
| `auto_install` | `bool` | — | **Required.** Automatically inject the JavaScript snippet for orange-clouded sites. Has no effect for gray-clouded `host` sites. Set explicitly because the API returns it on refresh; a null config would cause recurring diffs. |
| `enabled` | `bool` | `null` | Enable or disable RUM. Accepted only when `auto_install = true`. |
| `lite` | `bool` | `null` | When true, the JavaScript snippet is not injected for visitors from the EU. |

## Outputs

| Name | Description |
|---|---|
| `site_ids` | Map of site key => Web Analytics site identifier. |
| `site_tags` | Map of site key => site tag (identifier used in API paths). |
| `site_tokens` | Map of site key => public client-side beacon token (not sensitive). |
| `ruleset_ids` | Map of site key => attached ruleset ID, or `null` when none is present. |

## Example

```hcl
account_id = "00000000000000000000000000000000"

sites = {
  "docs-zone" = {
    zone_tag     = "11111111111111111111111111111111"
    auto_install = true
    enabled      = true
    lite         = false
  }
  "docs-host" = {
    account_id   = "22222222222222222222222222222222"
    host         = "docs.example.com"
    auto_install = false
  }
}
```

## Notes

- `cloudflare_web_analytics_rule` is not managed by this module (paid
  plans only; the Free plan allows zero rules). `ruleset_ids` is exposed
  so rules can be attached outside the module or added in a future
  release.
- Auto-install has no effect for gray-clouded `host` sites; embed the
  beacon manually using the snippet from the dashboard or the
  `site_token` output.
- `enabled`, `lite` and `host` are write-only upstream: the API response
  does not return them and the provider marks them `no_refresh`, so
  dashboard drift goes undetected. Confirm settings, especially `enabled`
  and `lite`, in the dashboard after the first apply. The documented
  create body omits `enabled` and `lite`; if a value did not stick on
  create, changing it forces an update call.
- Changing `account_id` replaces the site (`RequiresReplace`), issuing a
  new `site_tag` and `site_token`; re-embed the beacon on gray-clouded
  sites. Changes to `host`/`zone_tag` are in-place updates in provider
  v5 (v4 used `ForceNew`).
- Import leaves `host`, `enabled` and `lite` null, so the first plan
  shows in-place updates for configured values. Only provider releases
  including upstream `cloudflare/terraform-provider-cloudflare` PR #6682
  populate `zone_tag` from `ruleset.zone_tag`; older v5 releases may
  also plan that update.
- The caller needs `Account Settings Read` / `Account Settings Write`.

## Import

`cloudflare_web_analytics_site` ← `<account_id>/<site_tag>`, e.g.
`00000000000000000000000000000000/11111111111111111111111111111111`.
