variable "gateways" {
  description = "Map of Virtual Network Gateways (S2S/P2S VPN and ExpressRoute) keyed by an arbitrary identifier. Each entry creates one azurerm_virtual_network_gateway. SKU/type/vpn_type/generation interplay follows the Azure matrix: PolicyBased supports only the Basic SKU, UltraPerformance and ErGwScale are ExpressRoute-only, and AZ SKUs are region-dependent."
  type = map(object({
    name                                  = string
    resource_group_name                   = string
    location                              = string
    type                                  = string
    sku                                   = string
    vpn_type                              = optional(string, "RouteBased")
    generation                            = optional(string)
    active_active                         = optional(bool, false)
    bgp_enabled                           = optional(bool, false)
    bgp_route_translation_for_nat_enabled = optional(bool)
    default_local_network_gateway_id      = optional(string)
    dns_forwarding_enabled                = optional(bool)
    edge_zone                             = optional(string)
    ip_sec_replay_protection_enabled      = optional(bool, true)
    minimum_scale_unit                    = optional(number)
    maximum_scale_unit                    = optional(number)
    private_ip_address_enabled            = optional(bool)
    remote_vnet_traffic_enabled           = optional(bool)
    virtual_wan_traffic_enabled           = optional(bool)
    tags                                  = optional(map(string), {})
    ip_configurations = list(object({
      name                          = optional(string)
      subnet_id                     = string
      public_ip_address_id          = optional(string)
      private_ip_address_allocation = optional(string)
    }))
    bgp_settings = optional(object({
      asn         = optional(number)
      peer_weight = optional(number)
      peering_addresses = optional(list(object({
        ip_configuration_name = optional(string)
        apipa_addresses       = optional(list(string))
      })))
    }))
    custom_route_address_prefixes = optional(list(string))
    point_to_site = optional(object({
      address_space         = list(string)
      aad_tenant            = optional(string)
      aad_audience          = optional(string)
      aad_issuer            = optional(string)
      radius_server_address = optional(string)
      radius_server_secret  = optional(string)
      vpn_auth_types        = optional(list(string))
      vpn_client_protocols  = optional(list(string))
      root_certificates = optional(list(object({
        name             = string
        public_cert_data = string
      })), [])
      revoked_certificates = optional(list(object({
        name       = string
        thumbprint = string
      })), [])
      ipsec_policy = optional(object({
        dh_group                  = string
        ike_encryption            = string
        ike_integrity             = string
        ipsec_encryption          = string
        ipsec_integrity           = string
        pfs_group                 = string
        sa_lifetime_in_seconds    = number
        sa_data_size_in_kilobytes = number
      }))
      radius_servers = optional(list(object({
        address = string
        secret  = string
        score   = number
      })), [])
      client_connections = optional(list(object({
        name               = string
        policy_group_names = list(string)
        address_prefixes   = list(string)
      })), [])
    }))
    policy_groups = optional(list(object({
      name       = string
      is_default = optional(bool)
      priority   = optional(number)
      policy_members = list(object({
        name  = string
        type  = string
        value = string
      }))
    })), [])
  }))

  validation {
    condition     = alltrue([for g in var.gateways : contains(["Vpn", "ExpressRoute"], g.type)])
    error_message = "type must be \"Vpn\" or \"ExpressRoute\" — changing it forces replacement."
  }
  validation {
    condition = alltrue([for g in var.gateways : contains([
      "Basic", "Standard", "HighPerformance", "UltraPerformance", "ErGwScale",
      "ErGw1AZ", "ErGw2AZ", "ErGw3AZ", "VpnGw1", "VpnGw2", "VpnGw3", "VpnGw4",
      "VpnGw5", "VpnGw1AZ", "VpnGw2AZ", "VpnGw3AZ", "VpnGw4AZ", "VpnGw5AZ",
    ], g.sku)])
    error_message = "sku must be one of Basic, Standard, HighPerformance, UltraPerformance, ErGwScale, ErGw1AZ–ErGw3AZ, VpnGw1–VpnGw5 or VpnGw1AZ–VpnGw5AZ. A PolicyBased gateway supports only the Basic SKU; UltraPerformance and ErGwScale are ExpressRoute-only; not all SKUs exist in all regions."
  }
  validation {
    condition     = alltrue([for g in var.gateways : g.vpn_type != "PolicyBased" || g.sku == "Basic"])
    error_message = "a PolicyBased vpn_type supports only the Basic SKU (mirrors the provider rule)."
  }
  validation {
    condition     = alltrue([for g in var.gateways : g.sku != "UltraPerformance" && g.sku != "ErGwScale" || g.type == "ExpressRoute"])
    error_message = "the UltraPerformance and ErGwScale SKUs are only supported by ExpressRoute gateways (mirrors the provider rule)."
  }
  validation {
    condition     = alltrue([for g in var.gateways : g.generation == null || contains(["Generation1", "Generation2", "None"], g.generation)])
    error_message = "generation must be Generation1, Generation2 or None; Generation2 is only valid for SKUs above VpnGw2/VpnGw2AZ, and ExpressRoute gateways take None."
  }
  validation {
    condition     = alltrue([for g in var.gateways : g.sku != "ErGwScale" || (g.minimum_scale_unit != null && g.maximum_scale_unit != null)])
    error_message = "the ErGwScale SKU requires minimum_scale_unit and maximum_scale_unit (1–40 each; equal values for fixed-size, minimum >= 2 with maximum up to 40 for autoscaling)."
  }
  validation {
    condition     = alltrue([for g in var.gateways : (g.minimum_scale_unit == null || (g.minimum_scale_unit >= 1 && g.minimum_scale_unit <= 40)) && (g.maximum_scale_unit == null || (g.maximum_scale_unit >= 1 && g.maximum_scale_unit <= 40))])
    error_message = "minimum_scale_unit and maximum_scale_unit must be between 1 and 40 (ErGwScale only)."
  }
  validation {
    condition     = alltrue([for g in var.gateways : !g.active_active || contains(["HighPerformance", "UltraPerformance", "VpnGw1", "VpnGw2", "VpnGw3", "VpnGw4", "VpnGw5", "VpnGw1AZ", "VpnGw2AZ", "VpnGw3AZ", "VpnGw4AZ", "VpnGw5AZ", "ErGw1AZ", "ErGw2AZ", "ErGw3AZ", "ErGwScale"], g.sku)])
    error_message = "active_active requires a HighPerformance/UltraPerformance, VpnGw*, VpnGw*AZ, ErGw*AZ or ErGwScale SKU — the Basic and Standard SKUs do not support it."
  }
  validation {
    condition = alltrue(flatten([
      for key, g in var.gateways : [
        length(trimspace(g.name)) > 0 && length(trimspace(g.resource_group_name)) > 0 && length(trimspace(g.location)) > 0,
        [
          for other_key, w in var.gateways :
          key == other_key || lower(g.name) != lower(w.name) || lower(g.resource_group_name) != lower(w.resource_group_name)
        ]
      ]
    ]))
    error_message = "name, resource_group_name and location must not be empty, and gateway names must be unique within their resource group, case-insensitively."
  }
  validation {
    condition = alltrue(flatten([
      for key, g in var.gateways : [
        length(g.ip_configurations) >= 1 && length(g.ip_configurations) <= 3,
        g.active_active ? length(g.ip_configurations) >= 2 : true,
        g.point_to_site != null && g.active_active ? length(g.ip_configurations) >= 3 : true,
        g.type != "ExpressRoute" || alltrue([for c in g.ip_configurations : c.public_ip_address_id == null]),
        g.type == "ExpressRoute" || alltrue([for c in g.ip_configurations : c.public_ip_address_id != null && can(regex("^/", c.public_ip_address_id))]),
        alltrue([for c in g.ip_configurations : can(regex("^/", c.subnet_id))]),
      ]
    ]))
    error_message = "ip_configurations takes 1–3 entries; active-active requires at least 2 (3 when combined with point_to_site). Vpn gateways require public_ip_address_id on every configuration, ExpressRoute gateways must not set one. All subnet_id values must be full ARM resource IDs — the referenced subnets must be named GatewaySubnet."
  }
  validation {
    condition = alltrue(flatten([
      for g in var.gateways : [
        g.bgp_settings == null || g.bgp_settings.peer_weight == null || (g.bgp_settings.peer_weight >= 0 && g.bgp_settings.peer_weight <= 100),
        alltrue([for a in coalesce(g.bgp_settings != null ? g.bgp_settings.peering_addresses : null, []) : a.ip_configuration_name == null || length(a.ip_configuration_name) > 0]),
        g.custom_route_address_prefixes == null || alltrue([for p in g.custom_route_address_prefixes : length(p) > 0]),
      ]
    ]))
    error_message = "bgp_settings.peer_weight must be 0–100 when set, peering_addresses entries must reference an ip_configuration name when multiple configurations exist, and custom_route_address_prefixes entries must be non-empty CIDR blocks."
  }
  validation {
    condition = alltrue([for g in var.gateways : g.point_to_site == null || (
      length(g.point_to_site.address_space) > 0 &&
      (g.point_to_site.vpn_auth_types == null || alltrue([for t in g.point_to_site.vpn_auth_types : contains(["AAD", "Radius", "Certificate"], t)])) &&
      (g.point_to_site.vpn_client_protocols == null || alltrue([for p in g.point_to_site.vpn_client_protocols : contains(["SSTP", "IkeV2", "OpenVPN"], p)]))
    )])
    error_message = "point_to_site.address_space must be a non-empty CIDR list, vpn_auth_types entries must be AAD, Radius or Certificate (case-sensitive), and vpn_client_protocols entries must be SSTP, IkeV2 or OpenVPN (case-sensitive). AAD auth needs aad_tenant/aad_audience/aad_issuer; Radius auth needs radius_server_address and radius_server_secret or radius_servers entries; Certificate auth needs root_certificates entries."
  }
  validation {
    condition = alltrue(flatten([
      for g in var.gateways : [
        alltrue([for pg in g.policy_groups : alltrue([for m in pg.policy_members : contains(["AADGroupId", "CertificateGroupId", "RadiusAzureGroupId"], m.type)])]),
        g.point_to_site != null ? true : length(g.policy_groups) == 0,
      ]
    ]))
    error_message = "policy_groups.policy_members.type must be one of AADGroupId, CertificateGroupId or RadiusAzureGroupId, and policy_groups are only valid on gateways with a point_to_site configuration."
  }
  validation {
    condition     = alltrue([for g in var.gateways : g.default_local_network_gateway_id == null || can(regex("^/", g.default_local_network_gateway_id))])
    error_message = "default_local_network_gateway_id, when set (forced tunnelling), must be a full ARM resource ID (starts with \"/\")."
  }
  validation {
    condition     = alltrue([for g in var.gateways : length(g.tags) <= 50 && alltrue([for k, v in g.tags : length(k) <= 512 && length(v) <= 256])])
    error_message = "tags are limited to 50 entries per resource, keys to 512 characters and values to 256 characters (provider-enforced limits)."
  }
}
