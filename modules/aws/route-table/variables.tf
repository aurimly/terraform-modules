variable "route_tables" {
  description = "Map of AWS VPC route tables keyed by an arbitrary unique identifier. Routes and VGW propagations are managed via separate resources (never inline) so Gateway VPC Endpoints and standalone routes never conflict."
  type = map(object({
    name   = string
    vpc_id = string
    tags   = optional(map(string), {})
  }))
  default = {}

  validation {
    condition     = alltrue([for rt in var.route_tables : length(trimspace(rt.name)) > 0 && length(rt.name) <= 255])
    error_message = "name must be non-empty and at most 255 characters (AWS tag-value limit applied to Name)."
  }

  validation {
    condition     = alltrue([for rt in var.route_tables : length(trimspace(rt.vpc_id)) > 0])
    error_message = "vpc_id must be a non-empty VPC ID."
  }
}

variable "routes" {
  description = "Map of standalone AWS VPC routes keyed by an arbitrary unique identifier. Each entry targets an in-module route table via route_table_key or an external route table via route_table_id."
  type = map(object({
    route_table_key             = optional(string)
    route_table_id              = optional(string)
    destination_cidr_block      = optional(string)
    destination_ipv6_cidr_block = optional(string)
    destination_prefix_list_id  = optional(string)
    carrier_gateway_id          = optional(string)
    core_network_arn            = optional(string)
    egress_only_gateway_id      = optional(string)
    gateway_id                  = optional(string)
    local_gateway_id            = optional(string)
    nat_gateway_id              = optional(string)
    network_interface_id        = optional(string)
    transit_gateway_id          = optional(string)
    vpc_endpoint_id             = optional(string)
    vpc_peering_connection_id   = optional(string)
  }))
  default = {}

  validation {
    condition     = alltrue([for r in var.routes : (r.route_table_key != null) != (r.route_table_id != null)])
    error_message = "each route must set exactly one of route_table_key or route_table_id."
  }

  validation {
    condition = alltrue([
      for r in var.routes :
      (r.route_table_key == null ? true : length(trimspace(r.route_table_key)) > 0) &&
      (r.route_table_id == null ? true : length(trimspace(r.route_table_id)) > 0)
    ])
    error_message = "route_table_key and route_table_id, when set, must be non-empty."
  }

  validation {
    condition = alltrue([
      for r in var.routes : length([
        for d in [r.destination_cidr_block, r.destination_ipv6_cidr_block, r.destination_prefix_list_id] : d if d != null
      ]) == 1
    ])
    error_message = "each route must set exactly one destination: destination_cidr_block, destination_ipv6_cidr_block, or destination_prefix_list_id."
  }

  validation {
    condition = alltrue([
      for r in var.routes : r.destination_cidr_block == null ? true : try(
        cidrnetmask(r.destination_cidr_block) != "" && cidrsubnet(r.destination_cidr_block, 0, 0) == r.destination_cidr_block,
        false
      )
    ])
    error_message = "destination_cidr_block must be a valid IPv4 CIDR with host bits unset (e.g. 0.0.0.0/0 or 10.0.0.0/16)."
  }

  validation {
    condition = alltrue([
      for r in var.routes : r.destination_ipv6_cidr_block == null ? true : (
        !can(cidrnetmask(r.destination_ipv6_cidr_block)) && can(cidrhost(r.destination_ipv6_cidr_block, 0))
      )
    ])
    error_message = "destination_ipv6_cidr_block must be a valid IPv6 CIDR (e.g. ::/0 or 2001:db8::/32)."
  }

  validation {
    condition     = alltrue([for r in var.routes : r.destination_prefix_list_id == null ? true : length(trimspace(r.destination_prefix_list_id)) > 0])
    error_message = "destination_prefix_list_id, when set, must be non-empty."
  }

  validation {
    condition = alltrue([
      for r in var.routes : length([
        for t in [
          r.carrier_gateway_id,
          r.core_network_arn,
          r.egress_only_gateway_id,
          r.gateway_id,
          r.local_gateway_id,
          r.nat_gateway_id,
          r.network_interface_id,
          r.transit_gateway_id,
          r.vpc_endpoint_id,
          r.vpc_peering_connection_id,
        ] : t if t != null
      ]) == 1
    ])
    error_message = "each route must set exactly one target (carrier_gateway_id, core_network_arn, egress_only_gateway_id, gateway_id, local_gateway_id, nat_gateway_id, network_interface_id, transit_gateway_id, vpc_endpoint_id, or vpc_peering_connection_id)."
  }

  validation {
    condition = alltrue([
      for r in var.routes : alltrue([
        for t in [
          r.carrier_gateway_id,
          r.core_network_arn,
          r.egress_only_gateway_id,
          r.gateway_id,
          r.local_gateway_id,
          r.nat_gateway_id,
          r.network_interface_id,
          r.transit_gateway_id,
          r.vpc_endpoint_id,
          r.vpc_peering_connection_id,
        ] : t == null ? true : length(trimspace(t)) > 0
      ])
    ])
    error_message = "route target identifiers must be non-empty when set."
  }

  validation {
    condition     = alltrue([for r in var.routes : r.egress_only_gateway_id == null || r.destination_cidr_block == null])
    error_message = "egress_only_gateway_id is IPv6-only and cannot be paired with destination_cidr_block."
  }

  validation {
    condition = length(distinct([
      for r in var.routes : "${r.route_table_key != null ? "key:${r.route_table_key}" : "id:${r.route_table_id}"}|${r.destination_cidr_block != null ? "v4:${r.destination_cidr_block}" : r.destination_ipv6_cidr_block != null ? "v6:${try(cidrsubnet(r.destination_ipv6_cidr_block, 0, 0), r.destination_ipv6_cidr_block)}" : "pl:${r.destination_prefix_list_id}"}"
      if(r.route_table_key != null || r.route_table_id != null) && (r.destination_cidr_block != null || r.destination_ipv6_cidr_block != null || r.destination_prefix_list_id != null)
      ])) == length([
      for r in var.routes : true
      if(r.route_table_key != null || r.route_table_id != null) && (r.destination_cidr_block != null || r.destination_ipv6_cidr_block != null || r.destination_prefix_list_id != null)
    ])
    error_message = "each route table can have at most one route per destination CIDR or prefix list."
  }
}

variable "associations" {
  description = "Map of route table associations keyed by an arbitrary unique identifier. Each entry associates either a subnet (subnet_id) or an Internet/Virtual Private Gateway (gateway_id) with a route table."
  type = map(object({
    route_table_key = optional(string)
    route_table_id  = optional(string)
    subnet_id       = optional(string)
    gateway_id      = optional(string)
  }))
  default = {}

  validation {
    condition     = alltrue([for a in var.associations : (a.route_table_key != null) != (a.route_table_id != null)])
    error_message = "each association must set exactly one of route_table_key or route_table_id."
  }

  validation {
    condition = alltrue([
      for a in var.associations :
      (a.route_table_key == null ? true : length(trimspace(a.route_table_key)) > 0) &&
      (a.route_table_id == null ? true : length(trimspace(a.route_table_id)) > 0)
    ])
    error_message = "route_table_key and route_table_id, when set, must be non-empty."
  }

  validation {
    condition     = alltrue([for a in var.associations : (a.subnet_id != null) != (a.gateway_id != null)])
    error_message = "each association must set exactly one of subnet_id or gateway_id."
  }

  validation {
    condition = alltrue([
      for a in var.associations :
      (a.subnet_id == null ? true : length(trimspace(a.subnet_id)) > 0) &&
      (a.gateway_id == null ? true : length(trimspace(a.gateway_id)) > 0)
    ])
    error_message = "subnet_id and gateway_id, when set, must be non-empty."
  }

  validation {
    condition     = length(distinct([for a in var.associations : a.subnet_id if a.subnet_id != null])) == length([for a in var.associations : a.subnet_id if a.subnet_id != null])
    error_message = "subnet_id must be unique across associations (each subnet can associate with at most one route table)."
  }

  validation {
    condition     = length(distinct([for a in var.associations : a.gateway_id if a.gateway_id != null])) == length([for a in var.associations : a.gateway_id if a.gateway_id != null])
    error_message = "gateway_id must be unique across associations (each gateway can associate with at most one route table)."
  }
}

variable "main_route_table_associations" {
  description = "Map of VPC main route table associations keyed by an arbitrary unique identifier. Promotes a custom route table to be the VPC's main route table; do not combine with aws_default_route_table on the same VPC."
  type = map(object({
    vpc_id          = string
    route_table_key = optional(string)
    route_table_id  = optional(string)
  }))
  default = {}

  validation {
    condition     = alltrue([for m in var.main_route_table_associations : length(trimspace(m.vpc_id)) > 0])
    error_message = "vpc_id must be a non-empty VPC ID."
  }

  validation {
    condition     = alltrue([for m in var.main_route_table_associations : (m.route_table_key != null) != (m.route_table_id != null)])
    error_message = "each main route table association must set exactly one of route_table_key or route_table_id."
  }

  validation {
    condition = alltrue([
      for m in var.main_route_table_associations :
      (m.route_table_key == null ? true : length(trimspace(m.route_table_key)) > 0) &&
      (m.route_table_id == null ? true : length(trimspace(m.route_table_id)) > 0)
    ])
    error_message = "route_table_key and route_table_id, when set, must be non-empty."
  }

  validation {
    condition     = length(distinct([for m in var.main_route_table_associations : m.vpc_id])) == length(var.main_route_table_associations)
    error_message = "vpc_id must be unique across main_route_table_associations (each VPC has only one main route table)."
  }
}

variable "vpn_gateway_route_propagations" {
  description = "Map of Virtual Private Gateway route propagations keyed by an arbitrary unique identifier. Enables automatic BGP route propagation from a VGW into a route table."
  type = map(object({
    route_table_key = optional(string)
    route_table_id  = optional(string)
    vpn_gateway_id  = string
  }))
  default = {}

  validation {
    condition     = alltrue([for p in var.vpn_gateway_route_propagations : (p.route_table_key != null) != (p.route_table_id != null)])
    error_message = "each VPN gateway route propagation must set exactly one of route_table_key or route_table_id."
  }

  validation {
    condition = alltrue([
      for p in var.vpn_gateway_route_propagations :
      (p.route_table_key == null ? true : length(trimspace(p.route_table_key)) > 0) &&
      (p.route_table_id == null ? true : length(trimspace(p.route_table_id)) > 0)
    ])
    error_message = "route_table_key and route_table_id, when set, must be non-empty."
  }

  validation {
    condition     = alltrue([for p in var.vpn_gateway_route_propagations : length(trimspace(p.vpn_gateway_id)) > 0])
    error_message = "vpn_gateway_id must be a non-empty Virtual Private Gateway ID."
  }

  validation {
    condition = length(distinct([
      for p in var.vpn_gateway_route_propagations : "${p.route_table_key != null ? "key:${p.route_table_key}" : "id:${p.route_table_id}"}|${p.vpn_gateway_id}"
      if p.route_table_key != null || p.route_table_id != null
      ])) == length([
      for p in var.vpn_gateway_route_propagations : true
      if p.route_table_key != null || p.route_table_id != null
    ])
    error_message = "each (route table, vpn_gateway_id) pair must be unique across vpn_gateway_route_propagations."
  }
}
