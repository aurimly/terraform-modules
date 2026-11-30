# akamai/cps-third-party-enrollments

Map-keyed module for Akamai CPS third-party (customer-managed certificate)
enrollments (`akamai_cps_third_party_enrollment`): CPS generates the CSR,
you sign it with your CA, and CPS deploys the certificate through change
management. Feeds `akamai/edge-hostnames` (`certificate` = enrollment ID)
and `akamai/property` (`cert_provisioning_type = "CPS_MANAGED"`).

Researched against provider 12.x source; the `required_providers` floor
stays the repo-wide akamai `>= 12.0.0`.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `enrollments` | `map(object)` | — | Enrollments, keyed by an arbitrary unique ID. |

### `enrollments` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `common_name` | `string` | — | FQDN for the certificate. Immutable (forces replacement). |
| `sans` | `list(string)` | `null` | Subject alternative names secured by the certificate. |
| `secure_network` | `string` | — | `standard-tls` (not PCI compliant) or `enhanced-tls` (PCI compliant). Immutable. |
| `sni_only` | `bool` | — | Server Name Indication only. Immutable. |
| `contract_id` | `string` | — | Contract ID (`ctr_` prefix accepted). Immutable. |
| `signature_algorithm` | `string` | `null` | The SHA function; optional and diff-suppressed — changing it may require destroying the enrollment first. |
| `certificate_chain_type` | `string` | `default` | `default` or `symantec1kroot`. |
| `allow_duplicate_common_name` | `bool` | `false` | Allow a common name that already has an enrollment. |
| `acknowledge_pre_verification_warnings` | `bool` | `false` | Auto-acknowledge warnings raised before certificate verification. |
| `acknowledge_deletion_warnings` | `bool` | `false` | Acknowledge warnings during enrollment deletion (see Safe destroy). |
| `auto_approve_warnings` | `list(string)` | `null` | Warning strings to approve automatically during the change. |
| `change_management` | `bool` | `null` | When `false`, the certificate deploys to both staging and production networks without the change-management approval step. Read back from the platform. |
| `exclude_sans` | `bool` | `null` | When `true`, SANs are excluded from the CSR (for certificates that bundle their own SANs). |
| `admin_contact` | `object` | — | Certificate administrator at your organization — see `akamai/cps-dv-enrollments` README for the shape. |
| `tech_contact` | `object` | — | Akamai technical contact — same shape. |
| `organization` | `object` | — | Organization address details — same shape. |
| `csr` | `object` | — | CSR contents — same shape. `preferred_trust_chain` must stay unset (DV-only option; the provider rejects it for third-party enrollments). |
| `network_configuration` | `object` | — | Network/TLS settings — required; same shape as `akamai/cps-dv-enrollments`. |

## Outputs

| Name | Description |
|---|---|
| `enrollment_ids` | Enrollment IDs (numeric), keyed by key. |

## Provider

This module only declares `required_providers` (`akamai/akamai`, floor
`>= 12.0.0`), never a `provider {}` block. Configure the provider
(`.edgerc` credentials) at the consumer's Terragrunt unit and pin the exact
version at the root.

## Behavior notes

- **Third-party flow**: create generates the CSR (fetch it with the
  `akamai_cps_csr` data source or from the CPS UI), you sign it with your
  CA, and upload the signed certificate — the CPS UI, or the
  `akamai_cps_upload_certificate` resource. Apply returns once the
  enrollment reaches the `wait-upload-third-party` state; the certificate
  is then deployed through change management. Applies poll until then
  (provider default timeout 60 minutes).
- **`change_management`**: `false` skips the approval step and deploys to
  staging and production together. Whether change management is allowed at
  all depends on your contract.
- **Immutables**: `common_name`, `secure_network`, `sni_only`, and
  `contract_id` force replacement; most other fields update in place by
  starting a new CPS change. Changing `signature_algorithm` may require a
  destroy/re-apply cycle.
- **Safe destroy**: the resource carries `lifecycle { prevent_destroy =
  true }` — destroy (including removing a map entry) is refused until you
  lift the guard. When the deletion change then raises warnings, the
  provider cancels it and errors unless `acknowledge_deletion_warnings =
  true` — set the flag, apply, then destroy again.
- **Deletion impact**: deleting an enrollment used by a property hostname
  can break the property — remove the property hostname and any
  `enforce_mtls_settings` behavior first.
- Import: `{enrollment_id},{contract_id}`.

## Example

```hcl
module "third_party_enrollments" {
  source = "git::ssh://git@github.com/example/terraform-modules.git//modules/akamai/cps-third-party-enrollments?ref=v2.76.0"

  enrollments = {
    "web" = {
      common_name         = "www.example.com"
      secure_network      = "enhanced-tls"
      sni_only            = true
      contract_id         = "ctr_C-0N7RAC7"
      change_management   = true
      exclude_sans        = true
      auto_approve_warnings = [
        "CERTIFICATE_EXPIRED",
        "CERTIFICATE_NOT_YET_VALID",
      ]
      admin_contact = {
        first_name = "John"
        last_name  = "Smith"
        email      = "jsmith@example.com"
        phone      = "1-617-555-6789"
        city       = "Cambridge"
        country_code = "US"
      }
      tech_contact = {
        first_name = "Janet"
        last_name  = "Smithson"
        email      = "jsmithson@akamai.com"
        phone      = "1-617-555-6789"
      }
      organization = {
        name             = "Example Corporation"
        phone            = "1-617-555-6789"
        address_line_one = "1234 Main St."
        city             = "Cambridge"
        region           = "MA"
        postal_code      = "02142"
        country_code     = "US"
      }
      csr = {
        country_code        = "US"
        city                = "Cambridge"
        organization        = "Example Corporation"
        organizational_unit = "IT"
        state               = "MA"
      }
      network_configuration = {
        geography               = "core"
        disallowed_tls_versions = ["TLSv1", "TLSv1_1"]
      }
    }
  }
}
```
