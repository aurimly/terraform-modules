# equinix/fabric_ip_block

Map-keyed module for Equinix Fabric IP blocks (IPv4 and IPv6), identified
either by CIDR prefix or by prefix length.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `ip_blocks` | `map(object)` | — | IP blocks keyed by an arbitrary unique identifier. |

### `ip_blocks/<key>` object

| Attribute | Type | Required | Description |
|---|---|---|---|
| `type` | `string` | yes | `IPV4_IP_BLOCK` or `IPV6_IP_BLOCK` (validated). |
| `project` | `object` | yes | `{ project_id = string }` — Equinix IAM project id (validated non-empty). |
| `location` | `object` | no | `{ metro_code = string }` — two-letter metro code (e.g. `SV`, `DC`, `AM`) where the block is allocated. |
| `prefix` | `string` | no | Customer-owned CIDR, e.g. `192.0.2.0/28`. |
| `prefix_length` | `number` | no | CIDR prefix length (e.g. `28` for a `/28` block). |
| `account` | `object` | no | `{ account_number = string }` billing account. |

## Outputs

| Name | Description |
|---|---|
| `ip_blocks` | Map of key → `{ uuid, id, state, href, prefix, ownership }`. `ownership` is `EQUINIX` or `CUSTOMER`. The `uuid` is the Equinix-assigned object identifier other Fabric resources reference (e.g. the provider's `fabric_internet_access_service` customer routes take `ip_block.uuid`). |

## Provider

This module only declares `required_providers` (`equinix/equinix`, floor
`>= 5.3.0` — the resource first ships in that release), never a
`provider {}` block. Configure the provider (auth token or
`client_id`/`client_secret`) at the consumer's Terragrunt unit and pin the
exact version at the root.

Note: this module requires Terraform CLI. OpenTofu cannot install the
`equinix` provider from the registry (signature verification fails), and the
only workaround — manually installing the provider binary — is unsupported
and at the consumer's own risk.

## Update behavior

The resource is fully immutable: the provider's Update is a no-op warning,
and every field is force-new. Any change — including `prefix_length`,
`prefix` or a renamed map key — destroys and recreates the block. There is
no in-place update path.

## Safe destroy

Recreating a block releases its prefix and re-routes whatever referenced it. Remove references (routes, services) before
replacing a block, and treat keys as stable identifiers.

## Import

- **IP blocks cannot be imported.** The provider ships no import override.
  Brownfield blocks must be re-created under this module (or managed
  out-of-band with acknowledged drift).

## Example

```hcl
ip_blocks = {
  "dc-v4" = {
    type          = "IPV4_IP_BLOCK"
    project       = { project_id = "123456789012345" }
    location      = { metro_code = "DC" }
    prefix_length = 28
  }
  "sv-v6" = {
    type     = "IPV6_IP_BLOCK"
    project  = { project_id = "123456789012345" }
    location = { metro_code = "SV" }
    prefix   = "2001:db8:abcd::/48"
  }
}
```

## Related modules

- `equinix/fabric_asn` — ASNs in the same project; a public ASN's ownership
  signature flow and an IP block's routes are typically applied together.

The provider's `fabric_internet_access_service` resource consumes IP block
and ASN uuids (customer routes, ASN attachments); no module in this repo
covers it yet.
