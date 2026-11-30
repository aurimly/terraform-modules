# akamai/cloudlets

Map-keyed module for Akamai Cloudlets: policies (`akamai_cloudlets_policy`)
with optional per-policy activations (`akamai_cloudlets_policy_activation`)
— the same house pattern as `akamai/property`. Legacy (non-shared) policy
activations link to properties through `associated_properties`; shared
policies attach to properties through the Cloudlets behaviors in the
property rule tree (see `akamai/property`).

Researched against provider 12.x source; the `required_providers` floor
stays the repo-wide akamai `>= 12.0.0`.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `policies` | `map(object)` | — | Policies, keyed by an arbitrary unique ID. |

### `policies` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Policy name; unique. Also the import key. Shared policies cannot be renamed after creation. |
| `cloudlet_code` | `string` | — | Cloudlet type, uppercase: `ALB` (application load balancer), `AP` (API prioritization), `AS` (audience segmentation), `CD` (phased release), `ER` (edge redirector), `FR` (forward rewrite), `IG` (request control), `VP` (visitor prioritization). `ALB` and `VP` are legacy (non-shared) only. Immutable after creation. |
| `group_id` | `string` | — | Group ID (`grp_` prefix accepted); you need edit privileges on the group. |
| `description` | `string` | `null` | Policy description; suppressed when the policy version is active. |
| `match_rule_format` | `string` | `null` | Version of the match-rule schema, e.g. `1.0`. |
| `match_rules` | `string` | `null` | JSON array of match rules — build with the per-type rule data sources (`akamai_cloudlets_edge_redirector_match_rule`, `akamai_cloudlets_phased_release_match_rule`, etc. — all singular `_match_rule`) or `jsonencode`. The provider strips `location`/`akaRuleId` keys before diffing. A change creates a new policy version. |
| `is_shared` | `bool` | `false` | Shared (v3) vs legacy (v2) policy. Immutable — switching type requires a new policy. |
| `activation` | `object` | `null` | Optional activation — see below. Absent ⇒ no activation resource for the entry. |

### `activation` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `network` | `string` | — | `staging` or `production`. |
| `associated_properties` | `list(string)` | `null` | Property **names** to link to the policy on that network. Required for legacy (non-shared) activations; must not be set for shared policies (the provider rejects it there — shared-policy property association happens through the Cloudlets behavior in the property rule tree). |

## Outputs

| Name | Description |
|---|---|
| `policy_ids` | Cloudlets policy IDs, keyed by key. |
| `policy_versions` | Latest policy version per key — the version a configured activation points at. |
| `activation_statuses` | Activation status for entries with an activation, keyed by key. |

## Provider

This module only declares `required_providers` (`akamai/akamai`, floor
`>= 12.0.0`), never a `provider {}` block. Configure the provider
(`.edgerc` credentials) at the consumer's Terragrunt unit and pin the exact
version at the root.

## Behavior notes

- **Versioning**: `match_rules`, `description`, and `match_rule_format`
  changes create a new policy version; `name` and `group_id` update in
  place. A configured activation follows the latest version automatically
  (the activation resource's `version` is wired to the policy's current
  version) — updating rules re-activates on the configured network.
- **Immutables**: `cloudlet_code` and `is_shared` cannot change after
  creation; renaming a map key always destroys and recreates the policy
  (the key is module-side identity), which requires the policy to have no
  active versions.
- **Safe destroy**: the policy resource carries `lifecycle {
  prevent_destroy = true }` — destroy (including removing a map entry) is
  refused until you lift the guard, and the platform rejects deletion
  while any version is active. The activation resource is deliberately
  **not** guarded: destroying it deactivates — for legacy policies it
  removes the property associations for that network.
- **Long applies**: activation waits until the status is active on every
  linked property (provider default timeout 90 minutes for both
  resources); no `timeouts` override is exposed.
- Import: policy by **name** (`terraform import ... 'policy-name'` — the
  provider discovers V2 vs V3); activation by `{policy_id}:{network}`.

## Example

```hcl
data "akamai_cloudlets_edge_redirector_match_rule" "redirect" {
  match_rules = [
    {
      name        = "redirect-campaign"
      match_url   = "/campaign"
      status_code = 301
      redirect_url = "https://www.example.com/landing"
      matches = [
        {
          match_type     = "path"
          match_value    = "/campaign"
          match_operator = "contains"
        },
      ]
    },
  ]
}

module "cloudlets" {
  source = "git::ssh://git@github.com/example/terraform-modules.git//modules/akamai/cloudlets?ref=v2.77.0"

  policies = {
    "redirector" = {
      name          = "campaign-redirector"
      cloudlet_code = "ER"
      group_id      = "grp_12345"
      match_rules   = data.akamai_cloudlets_edge_redirector_match_rule.redirect.json
      activation = {
        network               = "staging"
        associated_properties = ["www-property"]
      }
    }
    "shared-audience" = {
      name          = "audience-segmentation-shared"
      cloudlet_code = "AS"
      group_id      = "grp_12345"
      is_shared     = true
      match_rules   = "<built with akamai_cloudlets_audience_segmentation_match_rule>"
      activation = {
        network = "production"
      }
    }
  }
}
```
