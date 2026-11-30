# azure/vm-scale-set

Map-keyed module for Azure virtual machine scale sets. Each entry creates
either an `azurerm_linux_virtual_machine_scale_set` or an
`azurerm_windows_virtual_machine_scale_set` depending on `os_type` — the
entry's key addresses whichever resource it lands in (same split as
`azure/virtual-machine`).

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `scale_sets` | `map(object)` | — | Scale sets, keyed by an arbitrary unique ID. |

Plan-time validation: `upgrade_mode` is `Manual`/`Automatic`/`Rolling` with
the API rules mirrored (`Rolling` requires `rolling_upgrade_policy`,
`automatic_os_upgrade_policy` only with Automatic/Rolling); `priority` is
`Regular`/`Spot` with `Spot` requiring `eviction_policy`; `instances` >= 0;
at most one `primary` network interface (required only when an entry has more
than one interface); disk enums (`Premium_LRS`,
`Standard_LRS`, `StandardSSD_LRS`, `StandardSSD_ZRS`, `Premium_ZRS`,
`PremiumV2_LRS`, `UltraSSD_LRS`; caching `None`/`ReadOnly`/`ReadWrite`);
`security_encryption_type` is `VMGuestStateOnly`/`DiskWithVMGuestState` and
requires `vtpm_enabled = true`; exactly one of `source_image_reference` or
`source_image_id`;
`identity_type` enum with `UserAssigned` requiring `identity_ids`;
OS-specific admin credential rules (Windows requires `admin_password`,
Linux needs keys unless password auth is enabled) and OS-specific field
rejection (Linux entries must not set `timezone`,
`automatic_updates_enabled`, `additional_unattend_content`,
`winrm_listeners` or `license_type`; Windows secrets certificates require
`store`); Windows-only `license_type` enum; unique names per resource group;
tag limits.

### `scale_sets` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `os_type` | `string` | — | `Linux` or `Windows`. Picks the resource. |
| `name` | `string` | — | Scale set name. Immutable. |
| `resource_group_name` | `string` | — | Resource group. Immutable. |
| `location` | `string` | — | Azure region (normalized). Immutable. |
| `sku` | `string` | — | VM size, e.g. `Standard_B2s`. Immutable. |
| `instances` | `number` | `2` | Instance count. Set 0 with autoscaling managed externally; see Notes. |
| `admin_username` | `string` | — | Local admin on each instance. Immutable. |
| `admin_password` | `string` | `null` | Windows requires it; Linux only with `disable_password_authentication = false`. |
| `disable_password_authentication` | `bool` | `true` | Linux only. |
| `admin_ssh_keys` | `list(object)` | `[]` | Linux only: `public_key` (required), `username` (required). Linux entries need at least one key unless password auth is enabled. |
| `computer_name_prefix` | `string` | computed upstream | Immutable. Windows limited to 9 chars, Linux to 61 (Azure rules). |
| `custom_data`, `user_data` | `string` | `null` | Base64-encoded (`base64encode(file("cloud-init.yaml"))`); provider validates encoding. |
| `upgrade_mode` | `string` | `Manual` | `Manual`, `Automatic`, `Rolling`. Immutable. `Rolling` requires `rolling_upgrade_policy`. |
| `health_probe_id` | `string` | `null` | Required for load-balancer health checks and automatic instance repair. |
| `overprovision` | `bool` | `true` | Immutable. |
| `priority` | `string` | `Regular` | `Regular`/`Spot`; immutable. `Spot` requires `eviction_policy`. |
| `eviction_policy` | `string` | `null` | `Deallocate`/`Delete`; immutable; Spot only. |
| `max_bid_price` | `number` | `null` | Spot price cap (>= 1 decimal); Spot only. |
| `provision_vm_agent` | `bool` | `true` | Immutable. |
| `single_placement_group` | `bool` | `null` | — |
| `zone_balance` | `bool` | `null` | Needs `zones` set. |
| `zones` | `list(string)` | `null` | Availability zones `"1"`/`"2"`/`"3"`. |
| `edge_zone` | `string` | `null` | Edge zone (zone-extended regions). Immutable. |
| `encryption_at_host_enabled` | `bool` | `null` | — |
| `secure_boot_enabled`, `vtpm_enabled` | `bool` | `null` | Trusted Launch (Gen2 images). |
| `platform_fault_domain_count` | `number` | computed upstream | 1–5. |
| `capacity_reservation_group_id`, `proximity_placement_group_id`, `host_group_id` | `string` | `null` | Full ARM resource IDs. |
| `extension_operations_enabled` | `bool` | `true` | Needs `provision_vm_agent = true`. |
| `extensions_time_budget` | `string` | null upstream | e.g. `PT30M`. |
| `do_not_run_extensions_on_overprovisioned_machines` | `bool` | `null` | — |
| `automatic_zone_rebalancing_enabled`, `resilient_vm_creation_enabled`, `resilient_vm_deletion_enabled` | `bool` | `null` | Resilience toggles (newer API surface). |
| `source_image_reference` | `object` | `null` | `publisher`, `offer`, `sku`, `version` — all required. |
| `source_image_id` | `string` | `null` | Full ARM ID; exactly one of the two image sources. |
| `identity_type` | `string` | `null` | `SystemAssigned`, `UserAssigned`, `SystemAssigned, UserAssigned`. |
| `identity_ids` | `list(string)` | `null` | Required for UserAssigned. |
| `ultra_ssd_enabled` | `bool` | `null` | Via `additional_capabilities`; immutable. |
| `os_disk` | `object` | — | `storage_account_type`, `caching` (required); optional `disk_size_gb`, `disk_encryption_set_id`, `secure_vm_disk_encryption_set_id`, `security_encryption_type` (`VMGuestStateOnly`/`DiskWithVMGuestState` — Confidential VM SKUs; `vtpm_enabled` must be true with it), `write_accelerator_enabled` (Premium only). Immutable. |
| `network_interfaces` | `list(object)` | — | 1–8 entries, each with an `ip_configurations` list (see below). Immutable. |
| `data_disks` | `list(object)` | `[]` | Each: `caching`, `storage_account_type`, `disk_size_gb`, `lun` (required); optional `name`, `create_option`, `disk_encryption_set_id`, `write_accelerator_enabled`. |
| `extensions` | `list(object)` | `[]` | Each: `name`, `publisher`, `type`, `type_handler_version` (required); optional `auto_upgrade_minor_version`, `automatic_upgrade_enabled`, `force_update_tag`, `provision_after_extensions`, `protected_settings`/`settings` (JSON strings). |
| `gallery_applications` | `list(object)` | `[]` | Each: `version_id` (required); optional `configuration_blob_uri`, `order`, `tag`. |
| `secrets` | `list(object)` | `[]` | Each: `key_vault_id` (ARM ID), `certificates` list with `url` (required) and `store` (Windows only, required). |
| `boot_diagnostics` | `object` | `null` | `storage_account_uri` — null inside the block uses platform-managed storage. |
| `rolling_upgrade_policy` | `object` | `null` | `max_batch_instance_percent`, `max_unhealthy_instance_percent`, `max_unhealthy_upgraded_instance_percent`, `pause_time_between_batches` (required); optional `cross_zone_upgrades_enabled`, `maximum_surge_instances_enabled`, `prioritize_unhealthy_instances_enabled`. |
| `automatic_os_upgrade_policy` | `object` | `null` | `automatic_os_upgrade_enabled`, `automatic_rollback_enabled` (both required). Automatic/Rolling only. |
| `automatic_instance_repair` | `object` | `null` | `enabled` (required), `grace_period`. Needs `health_probe_id` or an Application Health extension. |
| `scale_in` | `object` | `null` | `rule` (`Default`, `OldestVM`, `NewestVM`), `force_deletion_enabled`. |
| `termination_notification` | `object` | `null` | `enabled` (required), `timeout` (e.g. `PT5M`). |
| `spot_restore` | `object` | `null` | `enabled`, `timeout`. |
| `plan` | `object` | `null` | Marketplace image billing plan: `publisher`, `product`, `name` (all required). Immutable. |
| `license_type` | `string` | `null` | Windows only: `None`, `Windows_Client`, `Windows_Server` (AHB). |
| `timezone` | `string` | `null` | Windows only, e.g. `Pacific Standard Time`. |
| `automatic_updates_enabled` | `bool` | `true` | Windows only. |
| `additional_unattend_content` | `list(object)` | `[]` | Windows only: `setting` (`AutoLogon`/`FirstLogonCommands`), `content` (base64 XML). |
| `winrm_listeners` | `list(object)` | `[]` | Windows only: `protocol` (`Http`/`Https`), `certificate_url`. |
| `tags` | `map(string)` | `{}` | — |

### `network_interfaces` entries

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | NIC name inside the scale set. Immutable. |
| `primary` | `bool` | `null` | At most one NIC per entry may set `primary = true`; required when the entry has more than one interface (the provider infers it for a single NIC). Immutable. |
| `accelerated_networking_enabled`, `ip_forwarding_enabled` | `bool` | `null` | Immutable. |
| `auxiliary_mode`, `auxiliary_sku` | `string` | `null` | NIC auxiliary settings (NVIDIA/Azure specifics). |
| `dns_servers` | `list(string)` | `null` | Immutable. |
| `network_security_group_id` | `string` | `null` | Full ARM ID. Immutable. |
| `ip_configurations` | `list(object)` | — | Each: `name` (required), optional `primary`, `subnet_id`, `version`, and backend pool IDs (`application_gateway_backend_address_pool_ids`, `application_security_group_ids`, `load_balancer_backend_address_pool_ids`, `load_balancer_inbound_nat_rules_ids`). Immutable. |

## Outputs

| Name | Description |
|---|---|
| `scale_set_ids` | Scale set IDs (Linux and Windows), keyed by key. |
| `windows_scale_set_ids` | Windows scale set IDs, keyed by key. |
| `unique_ids` | Provider-assigned unique IDs, keyed by key. |

## Notes

- Autoscaling: `instances` is module-managed — if you scale via `azurerm_monitor_autoscale_setting`, set `instances` there too or use `ignore_changes` consumer-side to avoid flapping (the provider's own note).
- Rolling upgrades: changing the image or SKU with `upgrade_mode = Manual` does not touch running instances — use the instance refresh consumer-side or `upgrade_mode = Rolling` with the policy block.
- The provider parses referenced ARM IDs at plan time in 5.x — pass real IDs.

## Import

```shell
tofu import 'azurerm_linux_virtual_machine_scale_set.linux_scale_set["web"]' "/subscriptions/<id>/resourceGroups/<rg>/providers/Microsoft.Compute/virtualMachineScaleSets/<name>"
```

Windows entries import from `azurerm_windows_virtual_machine_scale_set.windows_scale_set[...]`.

## Example (Linux web tier behind a load balancer)

```hcl
module "web_scale_set" {
  source = "git::ssh://git@github.com/example/terraform-modules.git//modules/azure/vm-scale-set?ref=v2.73.0"

  scale_sets = {
    "web" = {
      os_type             = "Linux"
      name                = "vmss-web-prod"
      resource_group_name = "rg-web-prod"
      location            = "westeurope"
      sku                 = "Standard_B2s"
      instances           = 3
      admin_username      = "azureuser"
      zones               = ["1", "2", "3"]
      source_image_reference = {
        publisher = "Canonical"
        offer     = "ubuntu-24_04-lts"
        sku       = "server"
        version   = "latest"
      }
      os_disk = {
        storage_account_type = "Premium_LRS"
        caching              = "ReadOnly"
      }
      network_interfaces = [
        {
          name    = "vmss-web-nic"
          primary = true
          ip_configurations = [
            {
              name                                = "web-ip"
              load_balancer_backend_address_pool_ids = [dependency.lb.outputs.backend_address_pool_ids["web"]]
            },
          ]
        },
      ]
      admin_ssh_keys = [
        { public_key = var.admin_public_key, username = "azureuser" },
      ]
    }
  }
}
```
