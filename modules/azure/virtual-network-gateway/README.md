# azure/virtual-network-gateway

Map-keyed module for Azure Virtual Network Gateways: S2S/P2S VPN gateways
(`type = "Vpn"`) and ExpressRoute gateways (`type = "ExpressRoute"`).
Gateway connections (`azurerm_virtual_network_gateway_connection`) stay out
of scope — attach them consumer-side with this module's `gateway_ids` output.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `gateways` | `map(object)` | — | Gateways, keyed by an arbitrary unique ID. |

Plan-time validation: `type` is `Vpn`/`ExpressRoute`; `sku` from the full
Azure SKU list with the API matrix mirrored (`PolicyBased` only supports
`Basic`, `UltraPerformance`/`ErGwScale` are ExpressRoute-only,
`active_active` needs a supporting SKU, `ErGwScale` requires the scale units
1–40); `generation` enum; Vpn configurations need public IPs, ExpressRoute
configurations must not set them; point-to-site CIDR/auth/protocol enums;
policy groups only with point-to-site; names unique per resource group;
tag limits.

### `gateways` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Gateway name. Immutable — changing it forces replacement. |
| `resource_group_name` | `string` | — | Resource group. Immutable. |
| `location` | `string` | — | Azure region (normalized like `westeurope`). Immutable. |
| `type` | `string` | — | `Vpn` or `ExpressRoute`. Immutable. |
| `sku` | `string` | — | `Basic`, `Standard`, `HighPerformance`, `UltraPerformance`, `ErGwScale`, `ErGw1AZ`–`ErGw3AZ`, `VpnGw1`–`VpnGw5`, `VpnGw1AZ`–`VpnGw5AZ`. Moving between AZ and non-AZ SKUs forces replacement; not all SKUs exist in all regions. |
| `vpn_type` | `string` | `RouteBased` | `RouteBased` or `PolicyBased` (Vpn only; PolicyBased only with Basic). Immutable. |
| `generation` | `string` | `null` | `Generation1`, `Generation2`, or `None` (ExpressRoute). Immutable; Generation2 only for SKUs above VpnGw2(V2AZ). |
| `active_active` | `bool` | `false` | Requires ≥ 2 IP configurations (3 with point-to-site). |
| `bgp_enabled` | `bool` | `false` | Pair with `bgp_settings`. |
| `bgp_route_translation_for_nat_enabled` | `bool` | `false` upstream | — |
| `default_local_network_gateway_id` | `string` | `null` | ARM ID for forced tunnelling. |
| `dns_forwarding_enabled` | `bool` | `false` upstream | — |
| `edge_zone` | `string` | `null` | Edge zone (zone-extended regions). Immutable. |
| `ip_sec_replay_protection_enabled` | `bool` | `true` | — |
| `minimum_scale_unit` / `maximum_scale_unit` | `number` | `null` | `ErGwScale` only, 1–40. Equal = fixed-size; min ≥ 2 = autoscaling. |
| `private_ip_address_enabled` | `bool` | `false` upstream | — |
| `remote_vnet_traffic_enabled` / `virtual_wan_traffic_enabled` | `bool` | `false` upstream | Transit routing toggles. |
| `tags` | `map(string)` | `{}` | — |
| `ip_configurations` | `list(object)` | — | 1–3 blocks; see below. Immutable. |
| `bgp_settings` | `object` | `null` | `asn`, `peer_weight` (0–100), `peering_addresses` (list of `{ip_configuration_name, apipa_addresses}`). Required with BGP on multi-config or active-active gateways. |
| `custom_route_address_prefixes` | `list(string)` | `null` | Custom routes pushed to VPN clients (with point-to-site). |
| `point_to_site` | `object` | `null` | P2S config: `address_space` (required CIDR list), `aad_tenant`/`aad_audience`/`aad_issuer` (AAD auth), `radius_server_address`/`radius_server_secret` (radius auth), `vpn_auth_types` (`AAD`/`Radius`/`Certificate` — case-sensitive), `vpn_client_protocols` (`SSTP`/`IkeV2`/`OpenVPN` — case-sensitive; SSTP and IkeV2 incompatible with AAD auth), `root_certificates` (`name`, `public_cert_data` — PEM without markers/newlines), `revoked_certificates` (`name`, `thumbprint`), `ipsec_policy` (`dh_group`, `ike_encryption`, `ike_integrity`, `ipsec_encryption`, `ipsec_integrity`, `pfs_group`, `sa_lifetime_in_seconds`, `sa_data_size_in_kilobytes`), `radius_servers` (`address`, `secret`, `score` 1–30), `client_connections` (`name`, `policy_group_names`, `address_prefixes`). |
| `policy_groups` | `list(object)` | `[]` | P2S policy groups: `name`, `is_default`, `priority`, `policy_members` (each `name`, `type` — `AADGroupId`/`CertificateGroupId`/`RadiusAzureGroupId`, `value`). |

### `ip_configurations` entries

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | `vnetGatewayConfig` upstream | — |
| `subnet_id` | `string` | — | ARM ID of the gateway subnet — the subnet **must** be named `GatewaySubnet`, and each virtual network can hold at most one gateway. Wire from `azure/subnet`. |
| `public_ip_address_id` | `string` | `null` | ARM ID of a consumer-managed public IP (`azure/public-ip`). Required for Vpn, forbidden for ExpressRoute. UltraPerformance needs a Basic SKU IP. |
| `private_ip_address_allocation` | `string` | `Dynamic` upstream | Only `Dynamic` is supported by the service. |

## Outputs

| Name | Description |
|---|---|
| `gateway_ids` | Gateway IDs, keyed by key. |

## Notes

- Provisioning takes 30–60 minutes per gateway — size apply timeouts at the
  consumer level if needed.
- Forced tunnelling, BGP APIPA ranges (169.254.21.0–169.254.22.255) and
  region-specific SKU availability follow the provider's notes; failures
  surface at apply.
- Gateway connections, NAT rules and local network gateways are separate
  resources — not covered here.

## Import

```shell
tofu import 'azurerm_virtual_network_gateway.gateway["hub"]' "/subscriptions/<id>/resourceGroups/<rg>/providers/Microsoft.Network/virtualNetworkGateways/<name>"
```

## Example (active-active VPN gateway with BGP)

```hcl
module "vpn_gateway" {
  source = "git::ssh://git@github.com/example/terraform-modules.git//modules/azure/virtual-network-gateway?ref=v2.73.0"

  gateways = {
    "hub" = {
      name                = "vng-hub-prod"
      resource_group_name = "rg-hub-prod"
      location            = "westeurope"
      type                = "Vpn"
      sku                 = "VpnGw2AZ"
      active_active       = true
      bgp_enabled         = true
      ip_configurations = [
        {
          name                 = "primary"
          subnet_id            = dependency.subnet.outputs.subnet_ids["GatewaySubnet"]
          public_ip_address_id = dependency.public_ip.outputs.public_ip_ids["vng-primary"]
        },
        {
          name                 = "secondary"
          subnet_id            = dependency.subnet.outputs.subnet_ids["GatewaySubnet"]
          public_ip_address_id = dependency.public_ip.outputs.public_ip_ids["vng-secondary"]
        },
      ]
      bgp_settings = {
        asn         = 65515
        peer_weight = 50
        peering_addresses = [
          { ip_configuration_name = "primary" },
          { ip_configuration_name = "secondary" },
        ]
      }
    }
  }
}
```

An active-standby gateway takes a single `ip_configurations` entry and can
carry a `point_to_site` block; an active-active gateway combined with
point-to-site requires three IP configurations (Azure's rule, mirrored in the
module validation).
