locals {
  linux_scale_sets   = { for k, v in var.scale_sets : k => v if v.os_type == "Linux" }
  windows_scale_sets = { for k, v in var.scale_sets : k => v if v.os_type == "Windows" }
}

resource "azurerm_linux_virtual_machine_scale_set" "linux_scale_set" {
  for_each = local.linux_scale_sets

  name                = each.value.name
  resource_group_name = each.value.resource_group_name
  location            = each.value.location
  sku                 = each.value.sku
  instances           = each.value.instances

  admin_username                                    = each.value.admin_username
  admin_password                                    = each.value.admin_password
  disable_password_authentication                   = each.value.disable_password_authentication
  computer_name_prefix                              = each.value.computer_name_prefix
  custom_data                                       = each.value.custom_data
  user_data                                         = each.value.user_data
  upgrade_mode                                      = each.value.upgrade_mode
  health_probe_id                                   = each.value.health_probe_id
  overprovision                                     = each.value.overprovision
  priority                                          = each.value.priority
  eviction_policy                                   = each.value.eviction_policy
  max_bid_price                                     = each.value.max_bid_price
  provision_vm_agent                                = each.value.provision_vm_agent
  single_placement_group                            = each.value.single_placement_group
  zone_balance                                      = each.value.zone_balance
  zones                                             = each.value.zones
  edge_zone                                         = each.value.edge_zone
  encryption_at_host_enabled                        = each.value.encryption_at_host_enabled
  secure_boot_enabled                               = each.value.secure_boot_enabled
  vtpm_enabled                                      = each.value.vtpm_enabled
  platform_fault_domain_count                       = each.value.platform_fault_domain_count
  capacity_reservation_group_id                     = each.value.capacity_reservation_group_id
  proximity_placement_group_id                      = each.value.proximity_placement_group_id
  host_group_id                                     = each.value.host_group_id
  extension_operations_enabled                      = each.value.extension_operations_enabled
  extensions_time_budget                            = each.value.extensions_time_budget
  do_not_run_extensions_on_overprovisioned_machines = each.value.do_not_run_extensions_on_overprovisioned_machines
  automatic_zone_rebalancing_enabled                = each.value.automatic_zone_rebalancing_enabled
  resilient_vm_creation_enabled                     = each.value.resilient_vm_creation_enabled
  resilient_vm_deletion_enabled                     = each.value.resilient_vm_deletion_enabled
  source_image_id                                   = each.value.source_image_id
  tags                                              = each.value.tags

  dynamic "admin_ssh_key" {
    for_each = each.value.admin_ssh_keys
    content {
      public_key = admin_ssh_key.value.public_key
      username   = admin_ssh_key.value.username
    }
  }

  dynamic "source_image_reference" {
    for_each = each.value.source_image_reference != null ? [each.value.source_image_reference] : []
    content {
      publisher = source_image_reference.value.publisher
      offer     = source_image_reference.value.offer
      sku       = source_image_reference.value.sku
      version   = source_image_reference.value.version
    }
  }

  dynamic "os_disk" {
    for_each = [each.value.os_disk]
    content {
      storage_account_type             = os_disk.value.storage_account_type
      caching                          = os_disk.value.caching
      disk_size_gb                     = try(os_disk.value.disk_size_gb, null)
      disk_encryption_set_id           = try(os_disk.value.disk_encryption_set_id, null)
      secure_vm_disk_encryption_set_id = try(os_disk.value.secure_vm_disk_encryption_set_id, null)
      security_encryption_type         = try(os_disk.value.security_encryption_type, null)
      write_accelerator_enabled        = try(os_disk.value.write_accelerator_enabled, null)
    }
  }

  dynamic "network_interface" {
    for_each = each.value.network_interfaces
    content {
      name                           = network_interface.value.name
      primary                        = try(network_interface.value.primary, null)
      accelerated_networking_enabled = try(network_interface.value.accelerated_networking_enabled, null)
      auxiliary_mode                 = try(network_interface.value.auxiliary_mode, null)
      auxiliary_sku                  = try(network_interface.value.auxiliary_sku, null)
      dns_servers                    = try(network_interface.value.dns_servers, null)
      ip_forwarding_enabled          = try(network_interface.value.ip_forwarding_enabled, null)
      network_security_group_id      = try(network_interface.value.network_security_group_id, null)

      dynamic "ip_configuration" {
        for_each = network_interface.value.ip_configurations
        content {
          name                                         = ip_configuration.value.name
          primary                                      = try(ip_configuration.value.primary, null)
          subnet_id                                    = try(ip_configuration.value.subnet_id, null)
          version                                      = try(ip_configuration.value.version, null)
          application_gateway_backend_address_pool_ids = try(ip_configuration.value.application_gateway_backend_address_pool_ids, null)
          application_security_group_ids               = try(ip_configuration.value.application_security_group_ids, null)
          load_balancer_backend_address_pool_ids       = try(ip_configuration.value.load_balancer_backend_address_pool_ids, null)
          load_balancer_inbound_nat_rules_ids          = try(ip_configuration.value.load_balancer_inbound_nat_rules_ids, null)
        }
      }
    }
  }

  dynamic "data_disk" {
    for_each = each.value.data_disks
    content {
      name                      = try(data_disk.value.name, null)
      caching                   = data_disk.value.caching
      storage_account_type      = data_disk.value.storage_account_type
      disk_size_gb              = data_disk.value.disk_size_gb
      lun                       = data_disk.value.lun
      create_option             = try(data_disk.value.create_option, null)
      disk_encryption_set_id    = try(data_disk.value.disk_encryption_set_id, null)
      write_accelerator_enabled = try(data_disk.value.write_accelerator_enabled, null)
    }
  }

  dynamic "extension" {
    for_each = each.value.extensions
    content {
      name                       = extension.value.name
      publisher                  = extension.value.publisher
      type                       = extension.value.type
      type_handler_version       = extension.value.type_handler_version
      auto_upgrade_minor_version = try(extension.value.auto_upgrade_minor_version, null)
      automatic_upgrade_enabled  = try(extension.value.automatic_upgrade_enabled, null)
      force_update_tag           = try(extension.value.force_update_tag, null)
      provision_after_extensions = try(extension.value.provision_after_extensions, null)
      protected_settings         = try(extension.value.protected_settings, null)
      settings                   = try(extension.value.settings, null)
    }
  }

  dynamic "gallery_application" {
    for_each = each.value.gallery_applications
    content {
      version_id             = gallery_application.value.version_id
      configuration_blob_uri = try(gallery_application.value.configuration_blob_uri, null)
      order                  = try(gallery_application.value.order, null)
      tag                    = try(gallery_application.value.tag, null)
    }
  }

  dynamic "secret" {
    for_each = each.value.secrets
    content {
      key_vault_id = secret.value.key_vault_id

      dynamic "certificate" {
        for_each = secret.value.certificates
        content {
          url = certificate.value.url
        }
      }
    }
  }

  dynamic "boot_diagnostics" {
    for_each = each.value.boot_diagnostics != null ? [each.value.boot_diagnostics] : []
    content {
      storage_account_uri = try(boot_diagnostics.value.storage_account_uri, null)
    }
  }

  dynamic "rolling_upgrade_policy" {
    for_each = each.value.rolling_upgrade_policy != null ? [each.value.rolling_upgrade_policy] : []
    content {
      max_batch_instance_percent              = rolling_upgrade_policy.value.max_batch_instance_percent
      max_unhealthy_instance_percent          = rolling_upgrade_policy.value.max_unhealthy_instance_percent
      max_unhealthy_upgraded_instance_percent = rolling_upgrade_policy.value.max_unhealthy_upgraded_instance_percent
      pause_time_between_batches              = rolling_upgrade_policy.value.pause_time_between_batches
      cross_zone_upgrades_enabled             = try(rolling_upgrade_policy.value.cross_zone_upgrades_enabled, null)
      maximum_surge_instances_enabled         = try(rolling_upgrade_policy.value.maximum_surge_instances_enabled, null)
      prioritize_unhealthy_instances_enabled  = try(rolling_upgrade_policy.value.prioritize_unhealthy_instances_enabled, null)
    }
  }

  dynamic "automatic_os_upgrade_policy" {
    for_each = each.value.automatic_os_upgrade_policy != null ? [each.value.automatic_os_upgrade_policy] : []
    content {
      automatic_os_upgrade_enabled = automatic_os_upgrade_policy.value.automatic_os_upgrade_enabled
      automatic_rollback_enabled   = automatic_os_upgrade_policy.value.automatic_rollback_enabled
    }
  }

  dynamic "automatic_instance_repair" {
    for_each = each.value.automatic_instance_repair != null ? [each.value.automatic_instance_repair] : []
    content {
      enabled      = automatic_instance_repair.value.enabled
      grace_period = try(automatic_instance_repair.value.grace_period, null)
    }
  }

  dynamic "scale_in" {
    for_each = each.value.scale_in != null ? [each.value.scale_in] : []
    content {
      rule                   = try(scale_in.value.rule, null)
      force_deletion_enabled = try(scale_in.value.force_deletion_enabled, null)
    }
  }

  dynamic "termination_notification" {
    for_each = each.value.termination_notification != null ? [each.value.termination_notification] : []
    content {
      enabled = termination_notification.value.enabled
      timeout = try(termination_notification.value.timeout, null)
    }
  }

  dynamic "spot_restore" {
    for_each = each.value.spot_restore != null ? [each.value.spot_restore] : []
    content {
      enabled = try(spot_restore.value.enabled, null)
      timeout = try(spot_restore.value.timeout, null)
    }
  }

  dynamic "additional_capabilities" {
    for_each = each.value.ultra_ssd_enabled != null ? [1] : []
    content {
      ultra_ssd_enabled = each.value.ultra_ssd_enabled
    }
  }

  dynamic "plan" {
    for_each = each.value.plan != null ? [each.value.plan] : []
    content {
      publisher = plan.value.publisher
      product   = plan.value.product
      name      = plan.value.name
    }
  }

  dynamic "identity" {
    for_each = each.value.identity_type != null ? [1] : []
    content {
      type         = each.value.identity_type
      identity_ids = each.value.identity_ids
    }
  }
}

resource "azurerm_windows_virtual_machine_scale_set" "windows_scale_set" {
  for_each = local.windows_scale_sets

  name                = each.value.name
  resource_group_name = each.value.resource_group_name
  location            = each.value.location
  sku                 = each.value.sku
  instances           = each.value.instances

  admin_username                                    = each.value.admin_username
  admin_password                                    = each.value.admin_password
  computer_name_prefix                              = each.value.computer_name_prefix
  custom_data                                       = each.value.custom_data
  user_data                                         = each.value.user_data
  upgrade_mode                                      = each.value.upgrade_mode
  health_probe_id                                   = each.value.health_probe_id
  overprovision                                     = each.value.overprovision
  priority                                          = each.value.priority
  eviction_policy                                   = each.value.eviction_policy
  max_bid_price                                     = each.value.max_bid_price
  provision_vm_agent                                = each.value.provision_vm_agent
  single_placement_group                            = each.value.single_placement_group
  zone_balance                                      = each.value.zone_balance
  zones                                             = each.value.zones
  edge_zone                                         = each.value.edge_zone
  encryption_at_host_enabled                        = each.value.encryption_at_host_enabled
  secure_boot_enabled                               = each.value.secure_boot_enabled
  vtpm_enabled                                      = each.value.vtpm_enabled
  platform_fault_domain_count                       = each.value.platform_fault_domain_count
  capacity_reservation_group_id                     = each.value.capacity_reservation_group_id
  proximity_placement_group_id                      = each.value.proximity_placement_group_id
  host_group_id                                     = each.value.host_group_id
  extension_operations_enabled                      = each.value.extension_operations_enabled
  extensions_time_budget                            = each.value.extensions_time_budget
  do_not_run_extensions_on_overprovisioned_machines = each.value.do_not_run_extensions_on_overprovisioned_machines
  automatic_zone_rebalancing_enabled                = each.value.automatic_zone_rebalancing_enabled
  resilient_vm_creation_enabled                     = each.value.resilient_vm_creation_enabled
  resilient_vm_deletion_enabled                     = each.value.resilient_vm_deletion_enabled
  source_image_id                                   = each.value.source_image_id
  tags                                              = each.value.tags

  license_type              = each.value.license_type
  timezone                  = each.value.timezone
  automatic_updates_enabled = each.value.automatic_updates_enabled

  dynamic "additional_unattend_content" {
    for_each = each.value.additional_unattend_content
    content {
      setting = additional_unattend_content.value.setting
      content = additional_unattend_content.value.content
    }
  }

  dynamic "winrm_listener" {
    for_each = each.value.winrm_listeners
    content {
      protocol        = winrm_listener.value.protocol
      certificate_url = try(winrm_listener.value.certificate_url, null)
    }
  }

  dynamic "source_image_reference" {
    for_each = each.value.source_image_reference != null ? [each.value.source_image_reference] : []
    content {
      publisher = source_image_reference.value.publisher
      offer     = source_image_reference.value.offer
      sku       = source_image_reference.value.sku
      version   = source_image_reference.value.version
    }
  }

  dynamic "os_disk" {
    for_each = [each.value.os_disk]
    content {
      storage_account_type             = os_disk.value.storage_account_type
      caching                          = os_disk.value.caching
      disk_size_gb                     = try(os_disk.value.disk_size_gb, null)
      disk_encryption_set_id           = try(os_disk.value.disk_encryption_set_id, null)
      secure_vm_disk_encryption_set_id = try(os_disk.value.secure_vm_disk_encryption_set_id, null)
      security_encryption_type         = try(os_disk.value.security_encryption_type, null)
      write_accelerator_enabled        = try(os_disk.value.write_accelerator_enabled, null)
    }
  }

  dynamic "network_interface" {
    for_each = each.value.network_interfaces
    content {
      name                           = network_interface.value.name
      primary                        = try(network_interface.value.primary, null)
      accelerated_networking_enabled = try(network_interface.value.accelerated_networking_enabled, null)
      auxiliary_mode                 = try(network_interface.value.auxiliary_mode, null)
      auxiliary_sku                  = try(network_interface.value.auxiliary_sku, null)
      dns_servers                    = try(network_interface.value.dns_servers, null)
      ip_forwarding_enabled          = try(network_interface.value.ip_forwarding_enabled, null)
      network_security_group_id      = try(network_interface.value.network_security_group_id, null)

      dynamic "ip_configuration" {
        for_each = network_interface.value.ip_configurations
        content {
          name                                         = ip_configuration.value.name
          primary                                      = try(ip_configuration.value.primary, null)
          subnet_id                                    = try(ip_configuration.value.subnet_id, null)
          version                                      = try(ip_configuration.value.version, null)
          application_gateway_backend_address_pool_ids = try(ip_configuration.value.application_gateway_backend_address_pool_ids, null)
          application_security_group_ids               = try(ip_configuration.value.application_security_group_ids, null)
          load_balancer_backend_address_pool_ids       = try(ip_configuration.value.load_balancer_backend_address_pool_ids, null)
          load_balancer_inbound_nat_rules_ids          = try(ip_configuration.value.load_balancer_inbound_nat_rules_ids, null)
        }
      }
    }
  }

  dynamic "data_disk" {
    for_each = each.value.data_disks
    content {
      name                      = try(data_disk.value.name, null)
      caching                   = data_disk.value.caching
      storage_account_type      = data_disk.value.storage_account_type
      disk_size_gb              = data_disk.value.disk_size_gb
      lun                       = data_disk.value.lun
      create_option             = try(data_disk.value.create_option, null)
      disk_encryption_set_id    = try(data_disk.value.disk_encryption_set_id, null)
      write_accelerator_enabled = try(data_disk.value.write_accelerator_enabled, null)
    }
  }

  dynamic "extension" {
    for_each = each.value.extensions
    content {
      name                       = extension.value.name
      publisher                  = extension.value.publisher
      type                       = extension.value.type
      type_handler_version       = extension.value.type_handler_version
      auto_upgrade_minor_version = try(extension.value.auto_upgrade_minor_version, null)
      automatic_upgrade_enabled  = try(extension.value.automatic_upgrade_enabled, null)
      force_update_tag           = try(extension.value.force_update_tag, null)
      provision_after_extensions = try(extension.value.provision_after_extensions, null)
      protected_settings         = try(extension.value.protected_settings, null)
      settings                   = try(extension.value.settings, null)
    }
  }

  dynamic "gallery_application" {
    for_each = each.value.gallery_applications
    content {
      version_id             = gallery_application.value.version_id
      configuration_blob_uri = try(gallery_application.value.configuration_blob_uri, null)
      order                  = try(gallery_application.value.order, null)
      tag                    = try(gallery_application.value.tag, null)
    }
  }

  dynamic "secret" {
    for_each = each.value.secrets
    content {
      key_vault_id = secret.value.key_vault_id

      dynamic "certificate" {
        for_each = secret.value.certificates
        content {
          url   = certificate.value.url
          store = try(certificate.value.store, null)
        }
      }
    }
  }

  dynamic "boot_diagnostics" {
    for_each = each.value.boot_diagnostics != null ? [each.value.boot_diagnostics] : []
    content {
      storage_account_uri = try(boot_diagnostics.value.storage_account_uri, null)
    }
  }

  dynamic "rolling_upgrade_policy" {
    for_each = each.value.rolling_upgrade_policy != null ? [each.value.rolling_upgrade_policy] : []
    content {
      max_batch_instance_percent              = rolling_upgrade_policy.value.max_batch_instance_percent
      max_unhealthy_instance_percent          = rolling_upgrade_policy.value.max_unhealthy_instance_percent
      max_unhealthy_upgraded_instance_percent = rolling_upgrade_policy.value.max_unhealthy_upgraded_instance_percent
      pause_time_between_batches              = rolling_upgrade_policy.value.pause_time_between_batches
      cross_zone_upgrades_enabled             = try(rolling_upgrade_policy.value.cross_zone_upgrades_enabled, null)
      maximum_surge_instances_enabled         = try(rolling_upgrade_policy.value.maximum_surge_instances_enabled, null)
      prioritize_unhealthy_instances_enabled  = try(rolling_upgrade_policy.value.prioritize_unhealthy_instances_enabled, null)
    }
  }

  dynamic "automatic_os_upgrade_policy" {
    for_each = each.value.automatic_os_upgrade_policy != null ? [each.value.automatic_os_upgrade_policy] : []
    content {
      automatic_os_upgrade_enabled = automatic_os_upgrade_policy.value.automatic_os_upgrade_enabled
      automatic_rollback_enabled   = automatic_os_upgrade_policy.value.automatic_rollback_enabled
    }
  }

  dynamic "automatic_instance_repair" {
    for_each = each.value.automatic_instance_repair != null ? [each.value.automatic_instance_repair] : []
    content {
      enabled      = automatic_instance_repair.value.enabled
      grace_period = try(automatic_instance_repair.value.grace_period, null)
    }
  }

  dynamic "scale_in" {
    for_each = each.value.scale_in != null ? [each.value.scale_in] : []
    content {
      rule                   = try(scale_in.value.rule, null)
      force_deletion_enabled = try(scale_in.value.force_deletion_enabled, null)
    }
  }

  dynamic "termination_notification" {
    for_each = each.value.termination_notification != null ? [each.value.termination_notification] : []
    content {
      enabled = termination_notification.value.enabled
      timeout = try(termination_notification.value.timeout, null)
    }
  }

  dynamic "spot_restore" {
    for_each = each.value.spot_restore != null ? [each.value.spot_restore] : []
    content {
      enabled = try(spot_restore.value.enabled, null)
      timeout = try(spot_restore.value.timeout, null)
    }
  }

  dynamic "additional_capabilities" {
    for_each = each.value.ultra_ssd_enabled != null ? [1] : []
    content {
      ultra_ssd_enabled = each.value.ultra_ssd_enabled
    }
  }

  dynamic "plan" {
    for_each = each.value.plan != null ? [each.value.plan] : []
    content {
      publisher = plan.value.publisher
      product   = plan.value.product
      name      = plan.value.name
    }
  }

  dynamic "identity" {
    for_each = each.value.identity_type != null ? [1] : []
    content {
      type         = each.value.identity_type
      identity_ids = each.value.identity_ids
    }
  }
}
