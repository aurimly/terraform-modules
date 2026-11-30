mock_provider "azurerm" {
  # azurerm 5.x parses referenced resource IDs at plan time — the mock's
  # synthetic IDs must be real ARM IDs.
  mock_resource "azurerm_bastion_host" {
    defaults = {
      id       = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/bastionHosts/bas"
      dns_name = "bst-abc123.dns.bastioncore.azmk8s.io"
    }
  }
}

run "wiring" {
  command = plan

  variables {
    bastions = {
      "edge" = {
        name                = "bas-hub-prod"
        resource_group_name = "rg-hub-prod"
        location            = "westeurope"
        sku                 = "Standard"
        scale_units         = 4
        tunneling_enabled   = true
        ip_configuration = {
          name                 = "bastion-config"
          subnet_id            = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/AzureBastionSubnet"
          public_ip_address_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/publicIPAddresses/pip"
        }
      }
    }
  }

  assert {
    condition     = output.bastion_ids["edge"] == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/bastionHosts/bas"
    error_message = "IDs keyed by map key"
  }

  assert {
    condition     = output.bastion_dns_names["edge"] != ""
    error_message = "FQDNs exported per bastion"
  }
}

run "premium_private_only" {
  command = plan

  variables {
    bastions = {
      "private" = {
        name                = "bas-spoke-prod"
        resource_group_name = "rg-hub-prod"
        location            = "westeurope"
        sku                 = "Premium"
        ip_configuration = {
          name      = "bastion-config"
          subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/AzureBastionSubnet"
        }
      }
    }
  }

  assert {
    condition     = length(output.bastion_ids) == 1
    error_message = "Premium without public IP plans as Private-Only"
  }
}

run "developer_sku" {
  command = plan

  variables {
    bastions = {
      "dev" = {
        name                = "bas-dev"
        resource_group_name = "rg-dev"
        location            = "westeurope"
        sku                 = "Developer"
        virtual_network_id  = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet"
      }
    }
  }

  assert {
    condition     = length(output.bastion_ids) == 1
    error_message = "Developer bastion plans without ip_configuration"
  }
}

run "basic_with_premium_feature_fails" {
  command = plan

  variables {
    bastions = {
      "bad" = {
        name                = "bas-bad"
        resource_group_name = "rg"
        location            = "westeurope"
        sku                 = "Basic"
        tunneling_enabled   = true
        ip_configuration = {
          name                 = "bastion-config"
          subnet_id            = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/AzureBastionSubnet"
          public_ip_address_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/publicIPAddresses/pip"
        }
      }
    }
  }

  expect_failures = [var.bastions]
}

run "standard_without_public_ip_fails" {
  command = plan

  variables {
    bastions = {
      "bad" = {
        name                = "bas-bad"
        resource_group_name = "rg"
        location            = "westeurope"
        sku                 = "Standard"
        ip_configuration = {
          name      = "bastion-config"
          subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/AzureBastionSubnet"
        }
      }
    }
  }

  expect_failures = [var.bastions]
}
