# akamai/cps-dv-validations

Map-keyed module for Akamai CPS DV validation acknowledgements
(`akamai_cps_dv_validation`). Each entry acknowledges the Let's Encrypt
challenges of a `akamai/cps-dv-enrollments` enrollment's pending change,
moving it toward certificate issuance.

Researched against provider 12.x source; the `required_providers` floor
stays the repo-wide akamai `>= 12.0.0`.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `validations` | `map(object)` | — | Validations, keyed by an arbitrary unique ID. |

### `validations` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `enrollment_id` | `number` | — | ID of the DV enrollment to acknowledge (from `akamai/cps-dv-enrollments`' `enrollment_ids`). Immutable. |
| `sans` | `list(string)` | `null` | The enrollment's SANs — required when the SAN list changed after the enrollment was applied. Immutable. |
| `acknowledge_post_verification_warnings` | `bool` | `false` | Acknowledge post-verification warnings raised by the CA (e.g. name-existence warnings). |

## Outputs

| Name | Description |
|---|---|
| `statuses` | Change-management status of each validation's enrollment, keyed by key. |

## Provider

This module only declares `required_providers` (`akamai/akamai`, floor
`>= 12.0.0`), never a `provider {}` block. Configure the provider
(`.edgerc` credentials) at the consumer's Terragrunt unit and pin the exact
version at the root.

## Behavior notes

- **Order matters**: create the enrollment first, complete the DNS or HTTP
  challenge for each domain (one type per domain is enough), then apply
  this module. The create waits for the enrollment's change to reach
  domain-validation, acknowledges the challenges, and waits for a terminal
  change status.
- **Immutable**: `enrollment_id` and `sans` force replacement; there is no
  in-place update. Toggling `acknowledge_post_verification_warnings` on an
  existing entry is likewise rejected by the provider (no in-place update)
  — rename the map key to replace the acknowledgement.
- **Destroy is state-only** — no acknowledgement of the reverse kind is
  sent. For that reason the resource deliberately has **no**
  `prevent_destroy` guard; tearing down a certificate means flipping
  `prevent_destroy` on the enrollment module only.
- Import: `{enrollment_id}`.

## Example

```hcl
module "dv_validations" {
  source = "git::ssh://git@github.com/example/terraform-modules.git//modules/akamai/cps-dv-validations?ref=v2.76.0"

  validations = {
    "web" = {
      enrollment_id                          = module.dv_enrollments.enrollment_ids["web"]
      acknowledge_post_verification_warnings = true
    }
  }
}
```
