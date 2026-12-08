# equinix/fabric_internet_access_service

Map-keyed module for Equinix Fabric Internet Access (EIA) services. Each entry
creates one `equinix_fabric_internet_access_service` attached to existing
Fabric connections of type `IA_VC`.

**Billed service.** Each entry creates a billable Equinix Internet Access
service. `billing.type` selects the billing model (`FIXED`, `USAGE_BASED` or
`BURST_BASED`) and the module cannot know prices. The API returns
`billing.enabled` and `billing.start_date` in the output. Applying creates the
service; destroying it deprovisions it.

## Secrets in state

`bgp_auth_keys` is a separate sensitive variable keyed by service key
(`bgp_auth_keys["<service key>"]`), so the key stays out of plan output. It is
still stored in plain text in Terraform state. The provider does not read
`bgp_auth_key` back from the API; see Import.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `internet_access_services` | `map(object)` | — | Map of services keyed by an arbitrary unique identifier. |
| `bgp_auth_keys` | `map(string)` | `{}` | BGP authentication keys keyed by service key. Sensitive. |

### `internet_access_services/<key>` object

| Attribute | Type | Required | Description |
|---|---|---|---|
| `name` | `string` | yes | Service name; must not be empty. |
| `type` | `string` | yes | `SINGLE_IA` or `DUAL_IA` (case-sensitive). `DUAL_IA` takes exactly two connections. |
| `bandwidth` | `number` | no | Bandwidth in Mbps. Optional+computed upstream; changing it plans in place and fails at apply (see Update behavior). |
| `bandwidth_commit` | `number` | no | Minimum bandwidth commit for `BURST_BASED` billing. Same update caveat. |
| `project` | `object` | yes | `{ project_id = string }`, Equinix subscriber-assigned project ID. |
| `account` | `object` | yes | `{ account_number = string }`, the account the service is billed to. |
| `billing` | `object` | yes | `{ type = string }`, one of `FIXED`, `USAGE_BASED`, `BURST_BASED`. |
| `order` | `object` | no | `{ purchase_order_number = optional(string) }`. Other order fields are computed. |
| `routing_protocol` | `object` | yes | Routing configuration; see below. |
| `timeouts` | `object` | no | `{ delete = optional(string) }`, e.g. `"30m"`. Only `delete` is honored. |

### `routing_protocol` object

| Attribute | Type | Required | Description |
|---|---|---|---|
| `type` | `string` | yes | `BGP`, `DIRECT` or `STATIC` (case-sensitive). |
| `connections` | `list(object)` | yes | One entry, or exactly two for `DUAL_IA`; see below. |
| `customer_routes` | `list(object)` | no (default `[]`) | Customer routes announced through the service; see below. |
| `export_policy` | `string` | no | BGP only: `FULL`, `DEFAULT`, `FULL_DEFAULT` or `PARTIAL`. |
| `asn` | `object` | no | BGP only: `{ uuid = string }` from `equinix/fabric_asn`. |
| `customer_asn` | `number` | no | BGP only. |
| `customer_asn_range` | `string` | no | BGP only: `BITS_16` or `BITS_32`. |

For `DIRECT` and `STATIC` services the four BGP-only attributes must be left
unset; the provider would otherwise silently drop them, so the module rejects
the configuration at plan time. `bgp_auth_key` is supplied through
`bgp_auth_keys`, not per-object.

### `connections` entries

| Attribute | Type | Required | Description |
|---|---|---|---|
| `uuid` | `string` | yes | `IA_VC` connection uuid from `equinix/fabric_connection`. |
| `peering_ipv4` | `object` | no | `{ equinix_peer_ip = optional(string), equinix_vrrp_ip = optional(string) }`; Equinix assigns them when omitted. |
| `peering_ipv6` | `object` | no | Same shape as `peering_ipv4`. |

The customer-side peering addresses and prefixes are computed by the provider
and returned in the output.

### `customer_routes` entries

| Attribute | Type | Required | Description |
|---|---|---|---|
| `ip_block` | `object` | yes | `{ uuid = string }` from `equinix/fabric_ip_block`. |

### `asn` object

| Attribute | Type | Required | Description |
|---|---|---|---|
| `uuid` | `string` | yes | ASN uuid from `equinix/fabric_asn`. |

## Outputs

| Name | Description |
|---|---|
| `internet_access_services` | Map of key → `{ uuid, id, state, href, use_case, bandwidth, bandwidth_commit, locations, billing, connections, customer_routes }`. `uuid` is the import ID. Connection entries carry the Equinix-assigned peering IPs. |

## Provider

This module only declares `required_providers` (`equinix/equinix`, floor
`>= 5.4.0`), never a `provider {}` block. Configure the provider (auth token
or `client_id`/`client_secret`) at the consumer's Terragrunt unit and pin the
exact version at the root.

Note: this module requires Terraform CLI. OpenTofu cannot install the
`equinix` provider from the registry (signature verification fails), and the
only workaround — manually installing the provider binary — is unsupported
and at the consumer's own risk.

## Billing and destroy behavior

- Create issues the order and returns after a single read; it does not wait
  for `PROVISIONED`. The `state` output may still be `PROVISIONING` when apply
  returns.
- Destroy retries the DELETE while the API reports an active change
  (`EQ-7100063`) and waits up to `timeouts.delete` (default 30m) for
  `DEPROVISIONED`, `FAILED` or 404/403. **`FAILED` counts as done for
  Terraform** — check the Equinix portal afterwards.
- Destroy removes the service only. The `IA_VC` connections, IP blocks and
  ASNs are separate resources and are not deleted.
- A read that returns 403/404, or a service in `DEPROVISIONED` state, is
  removed from state.

## Update behavior

The provider's update path always errors ("in-place update of Internet Access
service is not supported yet"). The outcome depends on the attribute:

| Change | Plan | Apply |
|---|---|---|
| `type`, `routing_protocol.type`, `routing_protocol.connections`, `routing_protocol.export_policy`, `routing_protocol.asn`, `routing_protocol.customer_asn`, `routing_protocol.customer_asn_range`, `routing_protocol.bgp_auth_key`, `billing`, `account`, `project` | destroy/create | works; recreates a billed service |
| `name`, `bandwidth`, `bandwidth_commit`, `routing_protocol.customer_routes`, `order` | in place | fails at apply |

Use `terraform apply -replace=equinix_fabric_internet_access_service.internet_access_service["<key>"]`
for the second group. Replacement destroys and recreates a billed service;
the uuid and Equinix-assigned peering IPs may change. Renaming a map key has
the same effect. The module does not add `lifecycle` guards — they cannot be
conditional — so the table above is the contract.

## Example

A STATIC single-IA service with one customer route:

```hcl
internet_access_services = {
  "static-single" = {
    name    = "static-single"
    type    = "SINGLE_IA"
    project = { project_id = "123456789012345" }
    account = { account_number = "123456" }
    billing = { type = "FIXED" }
    routing_protocol = {
      type = "STATIC"
      connections = [
        { uuid = "87654321-4321-4321-4321-210987654321" }
      ]
      customer_routes = [
        { ip_block = { uuid = "11111111-2222-3333-4444-555555555555" } }
      ]
    }
  }
}
```

A BGP dual-IA service; the key comes from the sensitive variable:

```hcl
internet_access_services = {
  "bgp-dual" = {
    name    = "bgp-dual"
    type    = "DUAL_IA"
    project = { project_id = "123456789012345" }
    account = { account_number = "123456" }
    billing = { type = "USAGE_BASED" }
    routing_protocol = {
      type               = "BGP"
      export_policy      = "FULL"
      asn                = { uuid = "66666666-7777-8888-9999-000000000000" }
      customer_asn       = 64496
      customer_asn_range = "BITS_16"
      connections = [
        { uuid = "87654321-4321-4321-4321-210987654321" },
        { uuid = "87654321-4321-4321-4321-210987654322" },
      ]
    }
  }
}

bgp_auth_keys = {
  "bgp-dual" = "replace-with-a-strong-key"
}
```

The connections are `IA_VC` connections created by `equinix/fabric_connection`
against an Equinix-provided `IA_PROFILE` service profile. A Terragrunt wiring
example:

```hcl
dependency "fabric_connection" {
  config_path = "../fabric_connection"
  mock_outputs = {
    connections = {
      "ia-primary" = { uuid = "00000000-0000-0000-0000-000000000000" }
    }
  }
  mock_outputs_merge_strategy_with_state  = "deep_map_only"
  mock_outputs_allowed_terraform_commands = ["validate", "plan", "output"]
}

dependency "fabric_ip_block" {
  config_path = "../fabric_ip_block"
  mock_outputs = {
    ip_blocks = {
      "dc-v4" = { uuid = "11111111-2222-3333-4444-555555555555" }
    }
  }
  mock_outputs_merge_strategy_with_state  = "deep_map_only"
  mock_outputs_allowed_terraform_commands = ["validate", "plan", "output"]
}

dependency "fabric_asn" {
  config_path = "../fabric_asn"
  mock_outputs = {
    asns = {
      "customer-asn" = { uuid = "66666666-7777-8888-9999-000000000000" }
    }
  }
  mock_outputs_merge_strategy_with_state  = "deep_map_only"
  mock_outputs_allowed_terraform_commands = ["validate", "plan", "output"]
}
```

Then reference `dependency.fabric_connection.outputs.connections["ia-primary"].uuid`,
`dependency.fabric_ip_block.outputs.ip_blocks["dc-v4"].uuid` and
`dependency.fabric_asn.outputs.asns["customer-asn"].uuid`. The connections, IP
blocks and ASNs must exist before the service is applied.

## Import

- `equinix_fabric_internet_access_service` ← `<uuid>`
- The importer passes the ID through; no parent ID is needed.
- `export_policy`, `asn`, `customer_asn`, `customer_asn_range` and
  `bgp_auth_key` are not read back from the API and all are force-new. A
  config that sets any of them on an imported BGP service plans a replacement
  of a billed service. Import only non-BGP services, or set none of the five
  for BGP.
- The importer was confirmed from the provider source and a scratch
  `terraform import` probe; a full refresh after import was not tested here.

## Related modules

- `equinix/fabric_connection` — the `IA_VC` connections the service attaches
  to.
- `equinix/fabric_ip_block` — IP blocks referenced by `customer_routes`.
- `equinix/fabric_asn` — ASN referenced by `routing_protocol.asn`.
