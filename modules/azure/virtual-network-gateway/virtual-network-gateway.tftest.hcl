mock_provider "azurerm" {
  # azurerm 5.x parses referenced resource IDs at plan time — the mock's
  # synthetic IDs must be real ARM IDs.
  mock_resource "azurerm_virtual_network_gateway" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworkGateways/vng"
    }
  }
}

run "wiring" {
  command = plan

  variables {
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
            subnet_id            = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/GatewaySubnet"
            public_ip_address_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/publicIPAddresses/pip-primary"
          },
          {
            name                 = "secondary"
            subnet_id            = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/GatewaySubnet"
            public_ip_address_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/publicIPAddresses/pip-secondary"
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

  assert {
    condition     = output.gateway_ids["hub"] == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworkGateways/vng"
    error_message = "IDs keyed by map key"
  }
}

run "expressroute_single_ip_config" {
  command = plan

  variables {
    gateways = {
      "er" = {
        name                = "vng-er-prod"
        resource_group_name = "rg-hub-prod"
        location            = "westeurope"
        type                = "ExpressRoute"
        sku                 = "ErGw1AZ"
        generation          = "None"
        ip_configurations = [
          {
            name      = "er-config"
            subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/GatewaySubnet"
          },
        ]
      }
    }
  }

  assert {
    condition     = output.gateway_ids["er"] != ""
    error_message = "ExpressRoute gateway plans without public IPs"
  }
}

run "policy_based_with_wrong_sku_fails" {
  command = plan

  variables {
    gateways = {
      "bad" = {
        name                = "vng-bad"
        resource_group_name = "rg"
        location            = "westeurope"
        type                = "Vpn"
        sku                 = "VpnGw1"
        vpn_type            = "PolicyBased"
        ip_configurations = [
          {
            subnet_id            = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/GatewaySubnet"
            public_ip_address_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/publicIPAddresses/pip"
          },
        ]
      }
    }
  }

  expect_failures = [var.gateways]
}

run "vpn_without_public_ip_fails" {
  command = plan

  variables {
    gateways = {
      "bad" = {
        name                = "vng-bad"
        resource_group_name = "rg"
        location            = "westeurope"
        type                = "Vpn"
        sku                 = "VpnGw1"
        ip_configurations = [
          {
            subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/GatewaySubnet"
          },
        ]
      }
    }
  }

  expect_failures = [var.gateways]
}

run "certificate_auth_p2s" {
  command = plan

  variables {
    gateways = {
      "p2s" = {
        name                = "vng-p2s-prod"
        resource_group_name = "rg-hub-prod"
        location            = "westeurope"
        type                = "Vpn"
        sku                 = "VpnGw1"
        ip_configurations = [
          {
            name                 = "primary"
            subnet_id            = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/GatewaySubnet"
            public_ip_address_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/publicIPAddresses/pip"
          },
        ]
        point_to_site = {
          address_space        = ["172.16.20.0/24"]
          vpn_auth_types       = ["Certificate"]
          vpn_client_protocols = ["IkeV2", "SSTP"]
          root_certificates = [
            {
              name             = "corp-root-ca"
              public_cert_data = "MIIC5zCCAc+...base64-body-without-markers..."
            },
          ]
          ipsec_policy = {
            dh_group                  = "DHGroup2048"
            ike_encryption            = "AES256"
            ike_integrity             = "SHA256"
            ipsec_encryption          = "AES256"
            ipsec_integrity           = "SHA256"
            pfs_group                 = "PFS2048"
            sa_lifetime_in_seconds    = 27000
            sa_data_size_in_kilobytes = 102400000
          }
        }
      }
    }
  }

  assert {
    condition     = output.gateway_ids["p2s"] != ""
    error_message = "certificate-based P2S gateway plans clean"
  }
}

run "policy_group_without_p2s_fails" {
  command = plan

  variables {
    gateways = {
      "bad" = {
        name                = "vng-bad"
        resource_group_name = "rg"
        location            = "westeurope"
        type                = "Vpn"
        sku                 = "VpnGw1"
        ip_configurations = [
          {
            subnet_id            = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/GatewaySubnet"
            public_ip_address_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/publicIPAddresses/pip"
          },
        ]
        policy_groups = [
          {
            name           = "grp"
            policy_members = [{ name = "m", type = "AADGroupId", value = "00000000-0000-0000-0000-000000000000" }]
          },
        ]
      }
    }
  }

  expect_failures = [var.gateways]
}
