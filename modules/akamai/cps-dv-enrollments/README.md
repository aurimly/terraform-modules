# akamai/cps-dv-enrollments

Map-keyed module for Akamai CPS Let's Encrypt Domain Validated (DV) SAN
certificate enrollments (`akamai_cps_dv_enrollment`). Pairs with
`akamai/cps-dv-validations` (the acknowledgement step) and feeds
`akamai/edge-hostnames` (`certificate` = enrollment ID) and
`akamai/property` (`cert_provisioning_type = "CPS_MANAGED"`).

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
| `signature_algorithm` | `string` | — | `SHA-1` or `SHA-256`. |
| `contract_id` | `string` | — | Contract ID (`ctr_` prefix accepted). Immutable. |
| `certificate_chain_type` | `string` | `default` | `default` or `symantec1kroot`. |
| `allow_duplicate_common_name` | `bool` | `false` | Allow a common name that already has an enrollment. |
| `acknowledge_pre_verification_warnings` | `bool` | `false` | Auto-acknowledge warnings raised before certificate verification. |
| `acknowledge_deletion_warnings` | `bool` | `false` | Acknowledge warnings during enrollment deletion (see Safe destroy). |
| `admin_contact` | `object` | — | Certificate administrator at your organization — see contacts below. |
| `tech_contact` | `object` | — | Akamai technical contact — see contacts below. |
| `organization` | `object` | — | Organization address details — see below. |
| `csr` | `object` | — | CSR contents — see below. |
| `network_configuration` | `object` | — | Network/TLS settings — required; see below. |

Computed: `certificate_type` = `san`, `validation_type` = `dv`,
`registration_authority` = `lets-encrypt`.

### `admin_contact` / `tech_contact` object

Required: `first_name`, `last_name`, `email`, `phone`.
Optional: `title`, `organization`, `address_line_one`, `address_line_two`,
`city`, `region`, `postal_code`, `country_code`.

### `organization` object

Required: `name`, `phone`, `address_line_one`, `city`, `region`,
`postal_code`, `country_code`. Optional: `address_line_two`.

### `csr` object

Required: `country_code`, `city`, `organization`.
Optional: `organizational_unit`, `preferred_trust_chain` (DV-specific
Let's Encrypt trust chain preference), `state`.

### `network_configuration` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `geography` | `string` | — | `core` (most of the world, excluding specially licensed areas), `china+core`, or `russia+core` (the latter two need contract approval). |
| `disallowed_tls_versions` | `list(string)` | `null` | e.g. `["TLSv1", "TLSv1_1"]`. |
| `enable_for_all_sans` | `bool` | `true` when `sni_only` | Traffic direction uses all SANs. When explicitly `false`, `dns_names` is required. |
| `dns_names` | `list(string)` | `null` | Explicit DNS names for traffic direction when `enable_for_all_sans` is `false`; mutually exclusive with `enable_for_all_sans = true`, and both are rejected when `sni_only` is `false`. |
| `client_mutual_authentication` | `object` | `null` | mTLS trust chain config: `send_ca_list_to_client`, `ocsp_enabled`, `set_id` (mTLS Edge Truststore set). |
| `must_have_ciphers` | `string` | `ak-akamai-2020q1` | Mandatory cipher profile. |
| `preferred_ciphers` | `string` | `ak-akamai-2020q1` | Preferred cipher profile. |
| `ocsp_stapling` | `string` | `on` | `on`, `off`, or `not-set`. |
| `quic_enabled` | `bool` | `false` | Enable QUIC. |

## Outputs

| Name | Description |
|---|---|
| `enrollment_ids` | Enrollment IDs (numeric), keyed by key. |
| `dns_challenges` | Pending DNS-01 challenges (`domain`, `full_path`, `response_body`), keyed by key — create the validation records from these; validated challenges disappear. |
| `http_challenges` | Pending HTTP-01 challenges, keyed by key — serve `response_body` at `full_path`. |

## Provider

This module only declares `required_providers` (`akamai/akamai`, floor
`>= 12.0.0`), never a `provider {}` block. Configure the provider
(`.edgerc` credentials) at the consumer's Terragrunt unit and pin the exact
version at the root.

## Behavior notes

- **Long applies**: create and update poll until the CPS change is
  verified (provider default timeout 60 minutes); no `timeouts` override is
  exposed — consumers needing one can use the raw resource.
- **Immutables**: `common_name`, `secure_network`, `sni_only`, and
  `contract_id` force replacement; everything else updates in place by
  starting a new CPS change.
- **Validation flow**: create publishes DNS/HTTP challenges for each
  domain; complete one challenge type per domain (DNS record via your DNS
  provider or serve the HTTP response), then apply
  `akamai/cps-dv-validations` with the enrollment ID to acknowledge. The
  challenge outputs only contain pending, not-yet-validated challenges.
- **Safe destroy**: the resource carries `lifecycle { prevent_destroy =
  true }` — destroy (including removing a map entry) is refused until you
  lift the guard. When the deletion change then raises warnings, the
  provider cancels it and errors unless `acknowledge_deletion_warnings =
  true` — set the flag, apply, then destroy again.
- **Deletion impact**: deleting an enrollment used by a property hostname
  can break the property — remove the property hostname and any
  `enforce_mtls_settings` behavior first.
- Import: `{enrollment_id},{contract_id}` (the enrollment must be of
  validation type `dv`).

## Example

```hcl
module "dv_enrollments" {
  source = "git::ssh://git@github.com/example/terraform-modules.git//modules/akamai/cps-dv-enrollments?ref=v2.76.0"

  enrollments = {
    "web" = {
      common_name         = "www.example.com"
      sans                = ["api.example.com"]
      secure_network      = "enhanced-tls"
      sni_only            = true
      signature_algorithm = "SHA-256"
      contract_id         = "ctr_C-0N7RAC7"
      acknowledge_pre_verification_warnings = true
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

module "dv_validations" {
  source = "git::ssh://git@github.com/example/terraform-modules.git//modules/akamai/cps-dv-validations?ref=v2.76.0"

  validations = {
    "web" = {
      enrollment_id = module.dv_enrollments.enrollment_ids["web"]
    }
  }
}
```
