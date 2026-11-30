mock_provider "azurerm" {
  # azurerm 5.x parses referenced resource IDs at plan time — the mock's
  # synthetic IDs must be real ARM IDs.
  mock_resource "azurerm_linux_virtual_machine_scale_set" {
    defaults = {
      id                   = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Compute/virtualMachineScaleSets/vmss"
      unique_id            = "7169e54b-2a2c-4f2c-8f3c-3a2d0a9d5b71"
      computer_name_prefix = "vmss"
    }
  }
  mock_resource "azurerm_windows_virtual_machine_scale_set" {
    defaults = {
      id                   = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Compute/virtualMachineScaleSets/vmss"
      unique_id            = "7169e54b-2a2c-4f2c-8f3c-3a2d0a9d5b71"
      computer_name_prefix = "vmss"
    }
  }
}

run "wiring" {
  command = plan

  variables {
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
                name      = "web-ip"
                subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/snet"
              },
            ]
          },
        ]
        admin_ssh_keys = [
          { public_key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIB07kMWjA3mq9TvDPEE1M/Q5XJByXwJN1dvf0W+3eCUj", username = "azureuser" },
        ]
      }
    }
  }

  assert {
    condition     = output.scale_set_ids["web"] == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Compute/virtualMachineScaleSets/vmss"
    error_message = "IDs keyed by map key"
  }

  assert {
    condition     = output.unique_ids["web"] != ""
    error_message = "unique IDs exported per scale set"
  }
}

run "windows_entry" {
  command = plan

  variables {
    scale_sets = {
      "app" = {
        os_type             = "Windows"
        name                = "vmss-app-prod"
        resource_group_name = "rg-app-prod"
        location            = "westeurope"
        sku                 = "Standard_D4s_v5"
        instances           = 2
        admin_username      = "azureadmin"
        admin_password      = "P@ssw0rd-3d1f-4d29-b641-a9d08e9b8d71"
        license_type        = "Windows_Server"
        source_image_reference = {
          publisher = "MicrosoftWindowsServer"
          offer     = "WindowsServer"
          sku       = "2022-datacenter-azure-edition"
          version   = "latest"
        }
        os_disk = {
          storage_account_type = "Premium_LRS"
          caching              = "ReadWrite"
        }
        network_interfaces = [
          {
            name    = "vmss-app-nic"
            primary = true
            ip_configurations = [
              {
                name = "app-ip"
              },
            ]
          },
        ]
        winrm_listeners = [
          { protocol = "Http" },
        ]
      }
    }
  }

  assert {
    condition     = output.windows_scale_set_ids["app"] != ""
    error_message = "Windows entries land in the windows resource"
  }
}

run "spot_without_eviction_policy_fails" {
  command = plan

  variables {
    scale_sets = {
      "bad" = {
        os_type             = "Linux"
        name                = "vmss-bad"
        resource_group_name = "rg"
        location            = "westeurope"
        sku                 = "Standard_B2s"
        admin_username      = "azureuser"
        priority            = "Spot"
        source_image_reference = {
          publisher = "Canonical"
          offer     = "ubuntu-24_04-lts"
          sku       = "server"
          version   = "latest"
        }
        os_disk = {
          storage_account_type = "Standard_LRS"
          caching              = "ReadOnly"
        }
        network_interfaces = [
          {
            name    = "nic"
            primary = true
            ip_configurations = [
              { name = "ip" },
            ]
          },
        ]
        admin_ssh_keys = [
          { public_key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIB07kMWjA3mq9TvDPEE1M/Q5XJByXwJN1dvf0W+3eCUj", username = "azureuser" },
        ]
      }
    }
  }

  expect_failures = [var.scale_sets]
}

run "rolling_without_policy_fails" {
  command = plan

  variables {
    scale_sets = {
      "bad" = {
        os_type             = "Linux"
        name                = "vmss-bad"
        resource_group_name = "rg"
        location            = "westeurope"
        sku                 = "Standard_B2s"
        admin_username      = "azureuser"
        upgrade_mode        = "Rolling"
        source_image_reference = {
          publisher = "Canonical"
          offer     = "ubuntu-24_04-lts"
          sku       = "server"
          version   = "latest"
        }
        os_disk = {
          storage_account_type = "Standard_LRS"
          caching              = "ReadOnly"
        }
        network_interfaces = [
          {
            name    = "nic"
            primary = true
            ip_configurations = [
              { name = "ip" },
            ]
          },
        ]
        admin_ssh_keys = [
          { public_key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIB07kMWjA3mq9TvDPEE1M/Q5XJByXwJN1dvf0W+3eCUj", username = "azureuser" },
        ]
      }
    }
  }

  expect_failures = [var.scale_sets]
}

run "linux_no_keys_no_password_fails" {
  command = plan

  variables {
    scale_sets = {
      "bad" = {
        os_type             = "Linux"
        name                = "vmss-bad"
        resource_group_name = "rg"
        location            = "westeurope"
        sku                 = "Standard_B2s"
        admin_username      = "azureuser"
        source_image_reference = {
          publisher = "Canonical"
          offer     = "ubuntu-24_04-lts"
          sku       = "server"
          version   = "latest"
        }
        os_disk = {
          storage_account_type = "Standard_LRS"
          caching              = "ReadOnly"
        }
        network_interfaces = [
          {
            name    = "nic"
            primary = true
            ip_configurations = [
              { name = "ip" },
            ]
          },
        ]
      }
    }
  }

  expect_failures = [var.scale_sets]
}
