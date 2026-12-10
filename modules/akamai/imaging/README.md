# akamai/imaging

Map-keyed module for Akamai Image & Video Manager: policy sets
(`akamai_imaging_policy_set`) and image/video policies
(`akamai_imaging_policy_image`, `akamai_imaging_policy_video`). Policies
attach to an in-module policy set by key, or to an existing set by raw
`policyset_id` with an explicit type and contract.

Researched against provider 12.x source; the `required_providers` floor
stays the repo-wide akamai `>= 12.0.0`.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `policy_sets` | `map(object)` | `{}` | Policy sets keyed by an arbitrary stable ID. |
| `policies` | `map(object)` | `{}` | Image/video policies keyed by an arbitrary stable ID. |

### `policy_sets` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `contract_id` | `string` | — | Contract ID. The provider tolerates and suppresses a `ctr_` prefix here. |
| `name` | `string` | — | Policy set name. |
| `region` | `string` | — | `US`, `EMEA`, `ASIA`, `AUSTRALIA`, `JAPAN`, or `CHINA`. |
| `type` | `string` | — | `IMAGE` or `VIDEO`. Force-new. |

### `policies` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `policy_set_key` | `string` | `null` | Key of an in-module policy set. Exactly one of `policy_set_key` / `policyset_id`. |
| `policyset_id` | `string` | `null` | Raw existing policy set ID. Requires `contract_id` (bare) and `type`. |
| `contract_id` | `string` | `null` | Bare contract ID. Required with a raw `policyset_id`; when keyed, it must match the referenced set's contract (after stripping `ctr_`). The policy's own value takes precedence in the wiring. |
| `policy_id` | `string` | — | Policy ID, e.g. `.auto` or a named policy. Force-new. |
| `type` | `string` | `null` | `IMAGE` or `VIDEO`. Optional when keyed (derived from the set); required with a raw `policyset_id`; must match the set's type when both are set. |
| `json` | `string` | — | Raw provider policy JSON (a JSON object). |
| `activate_on_production` | `bool` | `false` | Save the policy version on the production network. |

## Outputs

| Name | Description |
|---|---|
| `policy_set_ids` | Policy set IDs keyed like `policy_sets`. |
| `policy_set_names` | Policy set names keyed like `policy_sets`. |
| `policy_set_types` | Policy set types keyed like `policy_sets`. |
| `policy_ids` | Policy resource IDs (`<policy_set_id>:<policy_id>`) keyed like `policies`. |
| `policy_versions` | Current policy versions keyed like `policies`. |

## Provider

Requires `akamai/akamai >= 12.0.0` and Terraform/OpenTofu `>= 1.9.0` (the
module uses cross-variable validation). Configure the provider at the
consumer unit level (`.edgerc` or explicit credentials); this module does not
declare a `provider` block.

## Behavior notes

- **Policy JSON.** `json` is the provider's raw policy payload. The
  `akamai_imaging_policy_image` / `akamai_imaging_policy_video` data sources
  generate it from a structured `policy` block — pass their `json` output
  straight in, or hand-write it.
- **Contract prefix.** Policy sets accept a `ctr_` prefix (the provider trims
  and suppresses the diff). Policy resources do **not**: their `contract_id`
  is ForceNew and sent verbatim, so the module strips a leading `ctr_` for
  you. The provider's policy import ID also needs the bare contract ID.
- **Destroy order.** The policy set delete refuses while named policies
  remain; removing the set from the configuration before its policies fails.
  The `.auto` policy is exempt (it is created with the set and cannot be
  deleted alone). `prevent_destroy` is set on the policy set — remove the
  lifecycle guard locally before deleting.
- **Production activation.** Setting `activate_on_production = false` after
  it was true only takes effect when the policy changes enough to qualify
  for a new version (provider behavior).
- **`environments`.** The provider's computed `environments` block exists from
  provider 12.1.0 and is not exposed by this module.
- **Drift.** The policy payload schema is provider-side; a payload that the
  provider accepts but later normalizes shows as a diff.

## Import

- Policy set: `<policy_set_id>:<contract_id>`
- Image policy: `<policy_id>:<policy_set_id>:<contract_id>`
- Video policy: `<policy_id>:<policy_set_id>:<contract_id>`

The policy import contract ID must be bare (no `ctr_` prefix); the provider
only trims the prefix for policy sets.

## Example

```hcl
data "akamai_imaging_policy_image" "auto" {
  policy {
    breakpoints {
      widths = [320, 640, 1024, 2048]
    }
    output {
      perceptual_quality = "mediumHigh"
    }
  }
}

module "imaging" {
  source = "git::ssh://git@github.com/aurimly/terraform-modules.git//modules/akamai/imaging?ref=v2.84.0"

  policy_sets = {
    site = {
      contract_id = "1-AB12"
      name        = "example-site"
      region      = "US"
      type        = "IMAGE"
    }
  }

  policies = {
    auto = {
      policy_set_key = "site"
      policy_id      = ".auto"
      json           = data.akamai_imaging_policy_image.auto.json
    }
  }
}
```
