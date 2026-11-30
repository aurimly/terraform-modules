# azure/bastion

Map-keyed module for Azure Bastion hosts. Each entry creates one
`azurerm_bastion_host` in the named resource group, in the subscription
configured on the provider, with a single `ip_configuration` block.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `bastions` | `map(object)` | — | Bastion hosts, keyed by an arbitrary unique ID. |

Plan-time validation: `sku` is one of `Developer`/`Basic`/`Standard`/`Premium`
(downgrading forces replacement); `file_copy_enabled`, `ip_connect_enabled`,
`kerberos_enabled`, `shareable_link_enabled` and `tunneling_enabled` are
Standard/Premium-only; `session_recording_enabled` is Premium-only;
`scale_units` is 2–50 (always 2 on Basic; changeable only on Standard and
Premium); Developer entries require `virtual_network_id` and must not set
`ip_configuration.public_ip_address_id`; Basic/Standard entries require a
public IP; names are non-empty and unique per resource group
case-insensitively; tags respect the 50-entry / 512-char key / 256-char value
limits.

### `bastions` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Bastion host name. Immutable — changing it forces replacement. |
| `resource_group_name` | `string` | — | Resource group. Immutable. |
| `location` | `string` | — | Azure region. The provider normalizes display names (`West Europe` → `westeurope`). Immutable. |
| `sku` | `string` | `Basic` | `Developer`, `Basic`, `Standard`, or `Premium`. Downgrading forces replacement. |
| `copy_paste_enabled` | `bool` | `true` | — |
| `file_copy_enabled` | `bool` | `false` upstream | Standard/Premium only. |
| `ip_connect_enabled` | `bool` | `false` upstream | Standard/Premium only. |
| `kerberos_enabled` | `bool` | `false` upstream | Standard/Premium only. |
| `scale_units` | `number` | `2` upstream | 2–50. Always 2 on Basic. |
| `session_recording_enabled` | `bool` | `false` upstream | Premium only. |
| `shareable_link_enabled` | `bool` | `false` upstream | Standard/Premium only. |
| `tunneling_enabled` | `bool` | `false` upstream | Standard/Premium only. |
| `virtual_network_id` | `string` | `null` | ARM ID; required for Developer (its only attachment), not used elsewhere. |
| `tags` | `map(string)` | `{}` | — |
| `zones` | `list(string)` | `null` | Availability zones (`"1"`, `"2"`, `"3"`); changing forces replacement. |
| `ip_configuration` | `object` | — | See below. Required for Basic/Standard/Premium; must be unset for Developer. Immutable. |

### `ip_configuration` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Configuration name. Immutable. |
| `subnet_id` | `string` | — | ARM ID of the `AzureBastionSubnet` subnet (at least /26) in the host's virtual network. Immutable. Wire it from `azure/subnet`'s `subnet_ids` output. |
| `public_ip_address_id` | `string` | `null` | ARM ID of a consumer-managed public IP (wire from `azure/public-ip`'s `public_ip_ids` output). Required for Basic/Standard; omit with Premium for Private-Only mode. Immutable. |

## Outputs

| Name | Description |
|---|---|
| `bastion_ids` | Bastion host IDs, keyed by key. |
| `bastion_dns_names` | FQDNs, keyed by key. |

## Notes

- Feature flags map to SKUs as follows: Basic = copy/paste only;
  Standard adds file copy, IP connect, Kerberos, shareable links, native
  client/tunneling and 2–50 scale units; Premium adds session recording and
  Private-Only deployments; Developer is a free, single-instance SKU attached
  to one virtual network without a public IP.
- The bastion subnet must be named `AzureBastionSubnet` and be at least /26 —
  create it with `azure/subnet` and pass its ID.

## Import

```shell
tofu import 'azurerm_bastion_host.bastion["edge"]' "/subscriptions/<id>/resourceGroups/<rg>/providers/Microsoft.Network/bastionHosts/<name>"
```

## Example (Standard with consumer-managed IP and subnet)

```hcl
module "bastion" {
  source = "git::ssh://git@github.com/example/terraform-modules.git//modules/azure/bastion?ref=v2.73.0"

  bastions = {
    "edge" = {
      name                = "bas-hub-prod"
      resource_group_name = "rg-hub-prod"
      location            = "westeurope"
      sku                 = "Standard"
      scale_units         = 4
      ip_configuration = {
        name                 = "bastion-config"
        subnet_id            = dependency.subnet.outputs.subnet_ids["AzureBastionSubnet"]
        public_ip_address_id = dependency.public_ip.outputs.public_ip_ids["bastion"]
      }
    }
    "private-only" = {
      name                = "bas-spoke-prod"
      resource_group_name = "rg-hub-prod"
      location            = "westeurope"
      sku                 = "Premium"
      ip_configuration = {
        name      = "bastion-config"
        subnet_id = dependency.subnet.outputs.subnet_ids["AzureBastionSubnet-spoke"]
      }
    }
  }
}
```
