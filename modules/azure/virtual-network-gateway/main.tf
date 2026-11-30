resource "azurerm_virtual_network_gateway" "gateway" {
  for_each = var.gateways

  name                = each.value.name
  resource_group_name = each.value.resource_group_name
  location            = each.value.location
  type                = each.value.type
  sku                 = each.value.sku

  vpn_type                              = each.value.vpn_type
  generation                            = each.value.generation
  active_active                         = each.value.active_active
  bgp_enabled                           = each.value.bgp_enabled
  bgp_route_translation_for_nat_enabled = each.value.bgp_route_translation_for_nat_enabled
  default_local_network_gateway_id      = each.value.default_local_network_gateway_id
  dns_forwarding_enabled                = each.value.dns_forwarding_enabled
  edge_zone                             = each.value.edge_zone
  ip_sec_replay_protection_enabled      = each.value.ip_sec_replay_protection_enabled
  minimum_scale_unit                    = each.value.minimum_scale_unit
  maximum_scale_unit                    = each.value.maximum_scale_unit
  private_ip_address_enabled            = each.value.private_ip_address_enabled
  remote_vnet_traffic_enabled           = each.value.remote_vnet_traffic_enabled
  virtual_wan_traffic_enabled           = each.value.virtual_wan_traffic_enabled
  tags                                  = each.value.tags

  dynamic "ip_configuration" {
    for_each = each.value.ip_configurations
    content {
      name                          = try(ip_configuration.value.name, null)
      subnet_id                     = ip_configuration.value.subnet_id
      public_ip_address_id          = try(ip_configuration.value.public_ip_address_id, null)
      private_ip_address_allocation = try(ip_configuration.value.private_ip_address_allocation, null)
    }
  }

  dynamic "bgp_settings" {
    for_each = each.value.bgp_settings != null ? [each.value.bgp_settings] : []
    content {
      asn         = try(bgp_settings.value.asn, null)
      peer_weight = try(bgp_settings.value.peer_weight, null)

      dynamic "peering_addresses" {
        for_each = bgp_settings.value.peering_addresses != null ? bgp_settings.value.peering_addresses : []
        content {
          ip_configuration_name = try(peering_addresses.value.ip_configuration_name, null)
          apipa_addresses       = try(peering_addresses.value.apipa_addresses, null)
        }
      }
    }
  }

  dynamic "custom_route" {
    for_each = each.value.custom_route_address_prefixes != null ? [1] : []
    content {
      address_prefixes = each.value.custom_route_address_prefixes
    }
  }

  dynamic "vpn_client_configuration" {
    for_each = each.value.point_to_site != null ? [each.value.point_to_site] : []
    content {
      address_space         = vpn_client_configuration.value.address_space
      aad_tenant            = try(vpn_client_configuration.value.aad_tenant, null)
      aad_audience          = try(vpn_client_configuration.value.aad_audience, null)
      aad_issuer            = try(vpn_client_configuration.value.aad_issuer, null)
      radius_server_address = try(vpn_client_configuration.value.radius_server_address, null)
      radius_server_secret  = try(vpn_client_configuration.value.radius_server_secret, null)
      vpn_auth_types        = try(vpn_client_configuration.value.vpn_auth_types, null)
      vpn_client_protocols  = try(vpn_client_configuration.value.vpn_client_protocols, null)

      dynamic "root_certificate" {
        for_each = vpn_client_configuration.value.root_certificates
        content {
          name             = root_certificate.value.name
          public_cert_data = root_certificate.value.public_cert_data
        }
      }

      dynamic "revoked_certificate" {
        for_each = vpn_client_configuration.value.revoked_certificates
        content {
          name       = revoked_certificate.value.name
          thumbprint = revoked_certificate.value.thumbprint
        }
      }

      dynamic "ipsec_policy" {
        for_each = vpn_client_configuration.value.ipsec_policy != null ? [vpn_client_configuration.value.ipsec_policy] : []
        content {
          dh_group                  = ipsec_policy.value.dh_group
          ike_encryption            = ipsec_policy.value.ike_encryption
          ike_integrity             = ipsec_policy.value.ike_integrity
          ipsec_encryption          = ipsec_policy.value.ipsec_encryption
          ipsec_integrity           = ipsec_policy.value.ipsec_integrity
          pfs_group                 = ipsec_policy.value.pfs_group
          sa_lifetime_in_seconds    = ipsec_policy.value.sa_lifetime_in_seconds
          sa_data_size_in_kilobytes = ipsec_policy.value.sa_data_size_in_kilobytes
        }
      }

      dynamic "radius_server" {
        for_each = vpn_client_configuration.value.radius_servers
        content {
          address = radius_server.value.address
          secret  = radius_server.value.secret
          score   = radius_server.value.score
        }
      }

      dynamic "virtual_network_gateway_client_connection" {
        for_each = vpn_client_configuration.value.client_connections
        content {
          name               = virtual_network_gateway_client_connection.value.name
          policy_group_names = virtual_network_gateway_client_connection.value.policy_group_names
          address_prefixes   = virtual_network_gateway_client_connection.value.address_prefixes
        }
      }
    }
  }

  dynamic "policy_group" {
    for_each = each.value.policy_groups
    content {
      name       = policy_group.value.name
      is_default = try(policy_group.value.is_default, null)
      priority   = try(policy_group.value.priority, null)

      dynamic "policy_member" {
        for_each = policy_group.value.policy_members
        content {
          name  = policy_member.value.name
          type  = policy_member.value.type
          value = policy_member.value.value
        }
      }
    }
  }
}
