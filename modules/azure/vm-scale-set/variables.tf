variable "scale_sets" {
  description = "Map of Azure virtual machine scale sets keyed by an arbitrary identifier. Each entry creates either an azurerm_linux_virtual_machine_scale_set or an azurerm_windows_virtual_machine_scale_set depending on os_type. Fields not available on one OS are enforced by validation; per-type unions (extensions, winrm, unattend content) pass through and are validated by the API."
  type = map(object({
    os_type                                           = string
    name                                              = string
    resource_group_name                               = string
    location                                          = string
    sku                                               = string
    instances                                         = optional(number, 2)
    admin_username                                    = string
    admin_password                                    = optional(string)
    disable_password_authentication                   = optional(bool, true)
    computer_name_prefix                              = optional(string)
    custom_data                                       = optional(string)
    user_data                                         = optional(string)
    upgrade_mode                                      = optional(string, "Manual")
    health_probe_id                                   = optional(string)
    overprovision                                     = optional(bool, true)
    priority                                          = optional(string, "Regular")
    eviction_policy                                   = optional(string)
    max_bid_price                                     = optional(number)
    provision_vm_agent                                = optional(bool, true)
    single_placement_group                            = optional(bool)
    zone_balance                                      = optional(bool)
    zones                                             = optional(list(string))
    edge_zone                                         = optional(string)
    encryption_at_host_enabled                        = optional(bool)
    secure_boot_enabled                               = optional(bool)
    vtpm_enabled                                      = optional(bool)
    platform_fault_domain_count                       = optional(number)
    capacity_reservation_group_id                     = optional(string)
    proximity_placement_group_id                      = optional(string)
    host_group_id                                     = optional(string)
    extension_operations_enabled                      = optional(bool, true)
    extensions_time_budget                            = optional(string)
    do_not_run_extensions_on_overprovisioned_machines = optional(bool)
    automatic_zone_rebalancing_enabled                = optional(bool)
    resilient_vm_creation_enabled                     = optional(bool)
    resilient_vm_deletion_enabled                     = optional(bool)
    source_image_reference = optional(object({
      publisher = string
      offer     = string
      sku       = string
      version   = string
    }))
    source_image_id   = optional(string)
    identity_type     = optional(string)
    identity_ids      = optional(list(string))
    ultra_ssd_enabled = optional(bool)
    os_disk = object({
      storage_account_type             = string
      caching                          = string
      disk_size_gb                     = optional(number)
      disk_encryption_set_id           = optional(string)
      secure_vm_disk_encryption_set_id = optional(string)
      security_encryption_type         = optional(string)
      write_accelerator_enabled        = optional(bool)
    })
    network_interfaces = list(object({
      name                           = string
      primary                        = optional(bool)
      accelerated_networking_enabled = optional(bool)
      auxiliary_mode                 = optional(string)
      auxiliary_sku                  = optional(string)
      dns_servers                    = optional(list(string))
      ip_forwarding_enabled          = optional(bool)
      network_security_group_id      = optional(string)
      ip_configurations = list(object({
        name                                         = string
        primary                                      = optional(bool)
        subnet_id                                    = optional(string)
        version                                      = optional(string)
        application_gateway_backend_address_pool_ids = optional(list(string))
        application_security_group_ids               = optional(list(string))
        load_balancer_backend_address_pool_ids       = optional(list(string))
        load_balancer_inbound_nat_rules_ids          = optional(list(string))
      }))
    }))
    data_disks = optional(list(object({
      name                      = optional(string)
      caching                   = string
      storage_account_type      = string
      disk_size_gb              = number
      lun                       = number
      create_option             = optional(string)
      disk_encryption_set_id    = optional(string)
      write_accelerator_enabled = optional(bool)
    })), [])
    extensions = optional(list(object({
      name                       = string
      publisher                  = string
      type                       = string
      type_handler_version       = string
      auto_upgrade_minor_version = optional(bool)
      automatic_upgrade_enabled  = optional(bool)
      force_update_tag           = optional(string)
      provision_after_extensions = optional(list(string))
      protected_settings         = optional(string)
      settings                   = optional(string)
    })), [])
    gallery_applications = optional(list(object({
      version_id             = string
      configuration_blob_uri = optional(string)
      order                  = optional(number)
      tag                    = optional(string)
    })), [])
    secrets = optional(list(object({
      key_vault_id = string
      certificates = list(object({
        url   = string
        store = optional(string)
      }))
    })), [])
    boot_diagnostics = optional(object({
      storage_account_uri = optional(string)
    }))
    rolling_upgrade_policy = optional(object({
      max_batch_instance_percent              = number
      max_unhealthy_instance_percent          = number
      max_unhealthy_upgraded_instance_percent = number
      pause_time_between_batches              = string
      cross_zone_upgrades_enabled             = optional(bool)
      maximum_surge_instances_enabled         = optional(bool)
      prioritize_unhealthy_instances_enabled  = optional(bool)
    }))
    automatic_os_upgrade_policy = optional(object({
      automatic_os_upgrade_enabled = bool
      automatic_rollback_enabled   = bool
    }))
    automatic_instance_repair = optional(object({
      enabled      = bool
      grace_period = optional(string)
    }))
    scale_in = optional(object({
      rule                   = optional(string)
      force_deletion_enabled = optional(bool)
    }))
    termination_notification = optional(object({
      enabled = bool
      timeout = optional(string)
    }))
    spot_restore = optional(object({
      enabled = optional(bool)
      timeout = optional(string)
    }))
    plan = optional(object({
      publisher = string
      product   = string
      name      = string
    }))
    admin_ssh_keys = optional(list(object({
      public_key = string
      username   = string
    })), [])
    # Windows-only
    license_type              = optional(string)
    timezone                  = optional(string)
    automatic_updates_enabled = optional(bool, true)
    additional_unattend_content = optional(list(object({
      setting = string
      content = string
    })), [])
    winrm_listeners = optional(list(object({
      protocol        = string
      certificate_url = optional(string)
    })), [])
    tags = optional(map(string), {})
  }))

  validation {
    condition     = alltrue([for v in var.scale_sets : contains(["Linux", "Windows"], v.os_type)])
    error_message = "os_type must be \"Linux\" or \"Windows\" (case-sensitive) — it picks the resource type each entry creates."
  }
  validation {
    condition = alltrue(flatten([
      for key, v in var.scale_sets : [
        length(trimspace(v.name)) > 0 && length(trimspace(v.resource_group_name)) > 0 && length(trimspace(v.location)) > 0,
        [
          for other_key, w in var.scale_sets :
          key == other_key || lower(v.name) != lower(w.name) || lower(v.resource_group_name) != lower(w.resource_group_name)
        ]
      ]
    ]))
    error_message = "name, resource_group_name and location must not be empty, and scale set names must be unique within their resource group, case-insensitively."
  }
  validation {
    condition     = alltrue([for v in var.scale_sets : length(trimspace(v.sku)) > 0])
    error_message = "sku must not be empty, e.g. \"Standard_B2s\"."
  }
  validation {
    condition     = alltrue([for v in var.scale_sets : v.instances >= 0])
    error_message = "instances must be zero or more (defaults to 2; 0 is valid with autoscaling managed outside this module)."
  }
  validation {
    condition     = alltrue([for v in var.scale_sets : contains(["Manual", "Automatic", "Rolling"], v.upgrade_mode)])
    error_message = "upgrade_mode must be Manual, Automatic or Rolling (all case-sensitive); changing it forces replacement."
  }
  validation {
    condition = alltrue([for v in var.scale_sets :
      v.upgrade_mode != "Rolling" || v.rolling_upgrade_policy != null
    ])
    error_message = "Rolling upgrade_mode requires a rolling_upgrade_policy block (provider rule)."
  }
  validation {
    condition = alltrue([for v in var.scale_sets :
      v.automatic_os_upgrade_policy == null || contains(["Automatic", "Rolling"], v.upgrade_mode)
    ])
    error_message = "automatic_os_upgrade_policy can only be specified when upgrade_mode is Automatic or Rolling (provider rule)."
  }
  validation {
    condition     = alltrue([for v in var.scale_sets : contains(["Regular", "Spot"], v.priority)])
    error_message = "priority must be Regular or Spot (changing it forces replacement)."
  }
  validation {
    condition = alltrue([for v in var.scale_sets :
      v.priority != "Spot" || v.eviction_policy != null
    ])
    error_message = "Spot priority requires an eviction_policy (Deallocate or Delete)."
  }
  validation {
    condition = alltrue([for v in var.scale_sets :
      v.eviction_policy == null || contains(["Deallocate", "Delete"], v.eviction_policy)
    ])
    error_message = "eviction_policy, when set, must be Deallocate or Delete (changing it forces replacement)."
  }
  validation {
    condition = alltrue([for v in var.scale_sets :
      v.automatic_instance_repair == null || v.automatic_instance_repair.enabled != true || v.health_probe_id != null || length(v.extensions) > 0
    ])
    error_message = "automatic_instance_repair requires a health_probe_id or an Application Health extension."
  }
  validation {
    condition = alltrue([for v in var.scale_sets :
      (v.source_image_reference != null) != (v.source_image_id != null)
    ])
    error_message = "set exactly one of source_image_reference or source_image_id — the provider enforces exactly-one-of across the image sources."
  }
  validation {
    condition = alltrue(flatten([
      for v in var.scale_sets : [
        v.source_image_reference == null || alltrue([
          length(trimspace(v.source_image_reference.publisher)) > 0,
          length(trimspace(v.source_image_reference.offer)) > 0,
          length(trimspace(v.source_image_reference.sku)) > 0,
          length(trimspace(v.source_image_reference.version)) > 0,
        ]),
        v.source_image_id == null || can(regex("^/", v.source_image_id)),
      ]
    ]))
    error_message = "source_image_reference attributes (publisher, offer, sku, version) must be non-empty when set; source_image_id, when set, must be a full ARM resource ID (starts with \"/\")."
  }
  validation {
    condition     = alltrue([for v in var.scale_sets : length(v.network_interfaces) >= 1 && length(v.network_interfaces) <= 8])
    error_message = "network_interfaces takes 1–8 entries."
  }
  validation {
    condition = alltrue([for v in var.scale_sets :
      sum([for n in v.network_interfaces : n.primary == true ? 1 : 0]) <= 1 && (length(v.network_interfaces) <= 1 || sum([for n in v.network_interfaces : n.primary == true ? 1 : 0]) == 1)
    ])
    error_message = "at most one network_interface may set primary = true, and entries with more than one interface must mark exactly one as primary (with a single interface the provider infers it)."
  }
  validation {
    condition = alltrue(flatten([
      for v in var.scale_sets : [
        contains(["Premium_LRS", "Standard_LRS", "StandardSSD_LRS", "StandardSSD_ZRS", "Premium_ZRS", "PremiumV2_LRS", "UltraSSD_LRS"], v.os_disk.storage_account_type),
        contains(["None", "ReadOnly", "ReadWrite"], v.os_disk.caching),
        alltrue([for d in v.data_disks : contains(["Premium_LRS", "Standard_LRS", "StandardSSD_LRS", "StandardSSD_ZRS", "Premium_ZRS", "PremiumV2_LRS", "UltraSSD_LRS"], d.storage_account_type) && contains(["None", "ReadOnly", "ReadWrite"], d.caching)]),
      ]
    ]))
    error_message = "os_disk/data_disk storage_account_type must be one of Premium_LRS, Standard_LRS, StandardSSD_LRS, StandardSSD_ZRS, Premium_ZRS, PremiumV2_LRS or UltraSSD_LRS and caching one of None, ReadOnly or ReadWrite (all case-sensitive)."
  }
  validation {
    condition = alltrue([for v in var.scale_sets :
      v.identity_type == null || contains(["SystemAssigned", "UserAssigned", "SystemAssigned, UserAssigned"], v.identity_type)
    ])
    error_message = "identity_type must be SystemAssigned, UserAssigned or SystemAssigned, UserAssigned. UserAssigned entries require identity_ids."
  }
  validation {
    condition = alltrue([for v in var.scale_sets :
      v.identity_type != "UserAssigned" || (v.identity_ids != null && length(v.identity_ids) > 0)
    ])
    error_message = "identity_type UserAssigned requires identity_ids."
  }
  validation {
    condition = alltrue([for v in var.scale_sets :
      v.os_type != "Windows" || v.admin_password != null
    ])
    error_message = "Windows entries require admin_password (the provider also plan-time-validates password complexity and reserved admin usernames, e.g. admin, root, guest)."
  }
  validation {
    condition = alltrue([for v in var.scale_sets :
      v.os_type != "Linux" || v.disable_password_authentication != true || v.admin_password == null
    ])
    error_message = "Linux entries with disable_password_authentication = true (the default) must leave admin_password unset."
  }
  validation {
    condition = alltrue([for v in var.scale_sets :
      v.os_type != "Linux" || v.disable_password_authentication == false || length(v.admin_ssh_keys) > 0
    ])
    error_message = "Linux entries must either set disable_password_authentication = false with an admin_password, or keep password authentication disabled with at least one admin_ssh_key."
  }
  validation {
    condition = alltrue([for v in var.scale_sets :
      v.os_type != "Windows" || length(v.admin_ssh_keys) == 0
    ])
    error_message = "Windows entries must leave admin_ssh_keys empty — the Windows resource has no admin_ssh_key block; use admin_password."
  }
  validation {
    condition = alltrue([for v in var.scale_sets :
      v.os_type != "Windows" || v.license_type == null || contains(["None", "Windows_Client", "Windows_Server"], v.license_type)
    ])
    error_message = "license_type (Windows only) must be None, Windows_Client or Windows_Server."
  }
  validation {
    condition = alltrue([for v in var.scale_sets :
      v.os_disk.security_encryption_type == null || contains(["VMGuestStateOnly", "DiskWithVMGuestState"], v.os_disk.security_encryption_type)
    ])
    error_message = "os_disk.security_encryption_type must be VMGuestStateOnly or DiskWithVMGuestState (Confidential VM SKUs; changing it forces replacement), and vtpm_enabled must be true when it is set."
  }
  validation {
    condition = alltrue([for v in var.scale_sets :
      v.os_disk.security_encryption_type == null || v.vtpm_enabled == true
    ])
    error_message = "vtpm_enabled must be true when os_disk.security_encryption_type is set (provider rule)."
  }
  validation {
    condition = alltrue([for v in var.scale_sets :
      v.os_type != "Windows" || alltrue([for s in v.secrets : alltrue([for c in s.certificates : c.store != null && length(c.store) > 0])])
    ])
    error_message = "Windows secrets certificates require store (the certificate store name, e.g. My) — the Windows resource marks it required."
  }
  validation {
    condition = alltrue([for v in var.scale_sets :
      v.os_type != "Linux" || (
        v.timezone == null &&
        v.automatic_updates_enabled == true &&
        length(v.additional_unattend_content) == 0 &&
        length(v.winrm_listeners) == 0 &&
        v.license_type == null
      )
    ])
    error_message = "timezone, automatic_updates_enabled, additional_unattend_content, winrm_listeners and license_type are Windows-only — Linux entries must leave them unset (Windows-only fields do not silently map onto the Linux resource)."
  }
  validation {
    condition = alltrue(flatten([
      for v in var.scale_sets : [
        v.boot_diagnostics == null || v.boot_diagnostics.storage_account_uri == null || can(regex("^https://", v.boot_diagnostics.storage_account_uri)),
        alltrue([for w in v.winrm_listeners : contains(["Http", "Https"], w.protocol)]),
        alltrue([for c in v.additional_unattend_content : contains(["AutoLogon", "FirstLogonCommands"], c.setting)]),
        alltrue([for pg in v.secrets : can(regex("^/", pg.key_vault_id))]),
      ]
    ]))
    error_message = "boot_diagnostics.storage_account_uri, when set, must be an https:// blob endpoint; winrm_listeners protocols must be Http or Https; additional_unattend_content settings must be AutoLogon or FirstLogonCommands; secrets.key_vault_id values must be full ARM resource IDs."
  }
  validation {
    condition     = alltrue([for v in var.scale_sets : length(v.tags) <= 50 && alltrue([for k, val in v.tags : length(k) <= 512 && length(val) <= 256])])
    error_message = "tags are limited to 50 entries per resource, keys to 512 characters and values to 256 characters (provider-enforced limits)."
  }
}
