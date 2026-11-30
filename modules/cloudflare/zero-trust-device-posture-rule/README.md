# cloudflare/zero-trust-device-posture-rule

Map-keyed module for Cloudflare Zero Trust device posture rules: WARP client
checks (file, application, OS version, disk encryption, third-party EDR
integrations, S2S integrations, and more) that Gateway policies match on via
the `device_posture` expression.

Researched against provider 5.29.0; the `required_providers` floor stays the
repo-wide `>= 5.0.0`.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `account_id` | `string` | — | Cloudflare account ID. |
| `rules` | `map(object)` | — | Rules, keyed by an arbitrary unique ID. |

### `rules` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Rule name. The module requires it (the schema marks it optional upstream, but an unnamed rule is useless). |
| `type` | `string` | — | `file`, `application`, `tanium`, `gateway`, `warp`, `disk_encryption`, `serial_number`, `sentinelone`, `carbonblack`, `firewall`, `os_version`, `domain_joined`, `client_certificate`, `client_certificate_v2`, `antivirus`, `unique_client_id`, `kolide`, `tanium_s2s`, `crowdstrike_s2s`, `intune`, `workspace_one`, `sentinelone_s2s`, or `custom_s2s`. |
| `description` | `string` | `null` | Rule description. |
| `schedule` | `string` | `5m` upstream | Polling frequency (minimum `1m`). |
| `expiration` | `string` | `null` | Validity window of a posture result (e.g. `1h`); empty keeps results valid until overwritten. |
| `match` | `list(object)` | `null` | Client conditions: `platform` — `windows`, `mac`, `linux`, `android`, `ios`, or `chromeos`. |
| `input` | `object` | `null` | Check parameters — the provider's full union below. Set only the fields the rule type needs; the API validates per type. |

### `input` fields (per type)

| Field | Type | Used by (examples) |
|---|---|---|
| `path`, `exists`, `sha256` | `string`, `bool`, `string` | `file` |
| `operating_system`, `os`, `os_distro_name`, `os_distro_revision`, `os_version_extra`, `operator` | strings | `os_version`, `firewall` |
| `enabled`, `operational_state`, `network_status` | strings/bool | `firewall`, `warp` |
| `application` variants: `name` via `cn`, `version`, `version_operator` | strings | `application` |
| `disk_encryption`: `require_all`, `check_disks` | bool, list | `disk_encryption` |
| `serial_number`: `id` (UUID of an Access list holding the serial numbers) | string | `serial_number` |
| `domain_joined`: `domain` | string | `domain_joined` |
| `client_certificate[_v2]`: `certificate_id`, `cn`, `check_private_key`, `extended_key_usage`, `subject_alternative_names`, `thumbprint`, `locations` (`paths`, `trust_stores`) | mixed | `client_certificate(_v2)` |
| EDR: `connection_id`, `infected`, `active_threats`, `is_active`, `last_seen`, `state`, `score`, `score_operator`, `total_score`, `risk_level`, `operator`, `eid_last_seen`, `sensor_config`, `compliance_status`, `count_operator`, `issue_count` (string), `overall` | mixed | `sentinelone`, `carbonblack`, `crowdstrike_s2s`, `intune`, `workspace_one`, `tanium*`, `kolide`, `custom_s2s` |
| `unique_client_id`: `id` (UUID of an Access list), `auth_state` | strings | `unique_client_id`, `kolide` |
| `gateway`: `update_window_days` | number | `gateway` |
| `antivirus`: `overall` | string | `antivirus` |

The exact per-type combination is validated by the API; unsupported fields on
a rule type are rejected or ignored upstream.

## Outputs

| Name | Description |
|---|---|
| `rule_ids` | Posture rule IDs, keyed by key — reference in Gateway `device_posture` expressions. |

## Provider

This module only declares `required_providers` (`cloudflare/cloudflare`, floor
`>= 5.0.0`), never a `provider {}` block. Configure the provider (API token
with Zero Trust Write) at the consumer's Terragrunt unit and pin the exact
version at the root.

Note: `enabled` is a computed, read-only attribute upstream (it is `false`
only for deprecated Kolide rules using `issue_count`) — it is not an input.

## Import

```shell
$ terraform import 'module.rules.cloudflare_zero_trust_device_posture_rule.rule["disk-encrypted"]' '<account_id>/<rule_id>'
```

## Safe destroy

`account_id` forces replacement; `name` and `type` update in place on provider
5.29.0. Renaming a map key always destroys and recreates the rule (the key is
module-side identity, not an API attribute). Gateway policies referencing the
old ID keep a dangling posture check reference until rewired to the new
`rule_ids` output — treat keys, names, and types as stable.

## Example (disk encryption + OS version)

```hcl
module "posture_rules" {
  source = "git::ssh://git@github.com/example/terraform-modules.git//modules/cloudflare/zero-trust-device-posture-rule?ref=v2.72.0"

  account_id = var.cloudflare_account_id

  rules = {
    "disk-encrypted" = {
      name        = "All disks encrypted"
      type        = "disk_encryption"
      description = "Require full-disk encryption on laptops"
      expiration  = "8h"
      match       = [{ platform = "mac" }, { platform = "windows" }]
      input = {
        require_all = true
        check_disks = ["/dev/disk1", "C:"]
      }
    }
    "os-current" = {
      name  = "macOS current"
      type  = "os_version"
      input = {
        operating_system = "mac"
        os               = "^14"
        operator         = ">="
      }
    }
  }
}
```
