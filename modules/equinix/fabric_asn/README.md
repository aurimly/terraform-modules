# equinix/fabric_asn

Map-keyed module for Equinix Fabric autonomous system numbers. A
`PRIVATE_ASN` is provisioned by Equinix in a given metro and range; a
`PUBLIC_ASN` is registered by number and RIR region and stays `PENDING`
until the signed ownership challenge is provided.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `asns` | `map(object)` | — | ASNs keyed by an arbitrary unique identifier. |
| `ownership_signatures` | `map(string)` | `{}` | Sensitive. Signed challenge messages keyed by the same keys as `asns`. |

### `asns/<key>` object

| Attribute | Type | Required | Description |
|---|---|---|---|
| `type` | `string` | yes | `PUBLIC_ASN` or `PRIVATE_ASN` (validated). |
| `project` | `object` | yes | `{ project_id = string }` — Equinix IAM project id (validated non-empty). |
| `number` | `number` | no | `PUBLIC_ASN`: the ASN to register (required there, validated); `PRIVATE_ASN`: leave unset — Equinix assigns it. |
| `rir_region` | `string` | no | `PUBLIC_ASN` RIR region: `AFRINIC`, `APNIC`, `ARIN`, `LACNIC` or `RIPE_NCC` (validated). Leave unset for `PRIVATE_ASN`. |
| `range` | `string` | no | `PRIVATE_ASN` range: `16_BIT` or `32_BIT` (validated). |
| `location` | `object` | no | `{ metro_code = string }` — `PRIVATE_ASN` metro. |
| `ownership_challenge_details` | `object` | no | `{ type = string }` — `RPKI` or `LOA` (validated). The signature itself goes in `var.ownership_signatures`, not here. |

### `ownership_signatures` map

| Key | Value |
|---|---|
| `<asns key>` | Signed challenge message for that ASN (sensitive). |

## Outputs

| Name | Description |
|---|---|
| `asns` | Map of key → `{ uuid, id, state, href, number }`. `state` stays `PENDING` for a `PUBLIC_ASN` until the signed challenge is provided. The `uuid` is what the provider's `fabric_internet_access_service` references as `routing_protocol.asn.uuid`. |
| `ownership_challenge_messages` | Map of key → challenge message to sign, for keys with `ownership_challenge_details` set. The message is not secret. |

## Provider

This module only declares `required_providers` (`equinix/equinix`, floor
`>= 5.4.0` — the resource first ships in that release), never a
`provider {}` block. Configure the provider (auth token or
`client_id`/`client_secret`) at the consumer's Terragrunt unit and pin the
exact version at the root.

Note: this module requires Terraform CLI. OpenTofu cannot install the
`equinix` provider from the registry (signature verification fails), and the
only workaround — manually installing the provider binary — is unsupported
and at the consumer's own risk.

## Public ASN ownership flow

1. Apply with `ownership_challenge_details = { type = ... }` and no
   signature. The create succeeds but the ASN stays `PENDING`.
2. Read the message from the `ownership_challenge_messages` output, sign it
   per the challenge type, and put the result in `ownership_signatures`
   under the same key.
3. Apply again. The signature is the only in-place update; the ASN then
   leaves `PENDING`.

Secrets handling: the signature is a separate `sensitive` variable keyed by
the ASN key — a sensitive value cannot feed `for_each`, and inlining it in
`asns` would write it to plan output.

## Update behavior

Everything except the ownership signature is create-only (RequiresReplace):
changing `type`, `number`, `rir_region`, `range`, `location` or the project
destroys and recreates the ASN, dropping an Equinix-assigned number.

## Safe destroy

Renaming a map key or changing any create-only field recreates the ASN.
A `PRIVATE_ASN` gets a new assigned number on recreate; a `PUBLIC_ASN`
re-registration re-runs the ownership challenge. Treat keys as stable
identifiers.

## Import

- `equinix_fabric_asn` ← `<uuid>`
- The framework import passes the ID through to `id`; a refresh reads the
  ASN by uuid. Importing a brownfield ASN does not re-run the ownership
  challenge (the ASN already exists).

## Example

```hcl
asns = {
  "public-example" = {
    type                        = "PUBLIC_ASN"
    number                      = 64496
    rir_region                  = "ARIN"
    project                     = { project_id = "123456789012345" }
    ownership_challenge_details = { type = "LOA" }
  }
  "private-dc" = {
    type     = "PRIVATE_ASN"
    range    = "16_BIT"
    location = { metro_code = "DC" }
    project  = { project_id = "123456789012345" }
  }
}
```

After the first apply, sign and pass the public challenge:

```hcl
ownership_signatures = {
  "public-example" = var.asn_loa_signature # sensitive, consumer-side
}
```

## Related modules

- `equinix/fabric_ip_block` — IP blocks in the same project, typically
  applied together with ASNs.

The provider's `fabric_internet_access_service` resource consumes ASN and
IP block uuids (`routing_protocol.asn.uuid`,
`customer_routes[].ip_block.uuid`); no module in this repo covers it yet.
