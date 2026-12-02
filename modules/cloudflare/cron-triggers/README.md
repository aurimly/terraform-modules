# cloudflare/cron-triggers

Map-keyed module for Cloudflare Workers cron triggers
(`cloudflare_workers_cron_trigger`): cron schedules attached to existing
Worker scripts by name. The module owns the schedules of a script; it
never creates the script — wire `script_name` from
`modules/cloudflare/workers_script`'s outputs, or manage the script with
wrangler.

Researched against provider 5.29.0 source; the `required_providers` floor
stays the repo-wide cloudflare `>= 5.0.0`.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `account_id` | `string` | `""` | Fallback account ID used when an entry omits its own `account_id`. Must be set if any entry omits it. |
| `cron_triggers` | `map(object)` | `{}` | Cron schedule sets, keyed by an arbitrary unique ID. |

### `cron_triggers` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `script_name` | `string` | — | The Worker script the schedules attach to (required, non-blank — validated). |
| `account_id` | `string` | `null` | Account override; falls back to `account_id` (validated — one of the two must be set). |
| `schedules` | `list(string)` | — | Complete cron expression strings, e.g. `*/5 * * * *` (each non-blank — validated). **May be empty**: `[]` clears the script's schedules. |

## Outputs

| Name | Description |
|---|---|
| `trigger_ids` | Cron trigger resource IDs (= the script names), keyed by key. |

## Provider

This module only declares `required_providers` (`cloudflare/cloudflare`,
floor `>= 5.0.0`), never a `provider {}` block. Configure the provider
(API token) at the consumer's Terragrunt unit and pin the exact version
at the root.

## Behavior notes

- **One resource per script, full-set PUT**: create and update both PUT
  the complete schedule list of the script — an entry owns the script's
  entire schedule set. Two entries for the same script (same resolved
  account) would overwrite each other, so `(account_id, script_name)`
  must be unique within the module (validated; script names are
  case-sensitive API keys).
- **Destroy is a no-op in the provider**: the provider's delete is an
  empty request, so `terraform destroy` leaves the schedules live at the
  API — the provider itself warns about this at plan. To remove a
  script's schedules, set `schedules = []` on the entry (the update PUTs
  an empty set), then remove the entry — its no-op delete is safe once
  the schedules are cleared. Removing an entry while it still has
  schedules leaves them live with no Terraform handle.
- **Script ownership**: script content stays with wrangler /
  `modules/cloudflare/workers_script`; this module only manages when the
  script runs.
- **Resource naming**: the v5 provider renamed the resource to
  `cloudflare_workers_cron_trigger` (v4's
  `cloudflare_worker_cron_triggers` also reshaped `schedules` from a map
  to a list of `{cron}` objects) — unreachable at this module's floor.

## Import

`cloudflare_workers_cron_trigger` ← `<account_id>/<script_name>`.

## Example

```hcl
module "cron" {
  source = "git::ssh://git@github.com/example/terraform-modules.git//modules/cloudflare/cron-triggers?ref=v2.79.0"

  account_id = "023e105f4ecef8ad9ca31a8372d0c353"

  cron_triggers = {
    "cleaner" = {
      script_name = "example-cleaner"
      schedules   = ["*/5 * * * *", "0 3 * * 1"]
    }
    "reporter" = {
      script_name = "example-reporter"
      schedules   = ["0 12 * * *"]
    }
    "cleared" = {
      script_name = "example-cleared"
      schedules   = []
    }
  }
}
```
