locals {
  route_route_table_ids = {
    for k, r in var.routes : k => r.route_table_key != null ? try(aws_route_table.rt[r.route_table_key].id, null) : r.route_table_id
  }

  association_route_table_ids = {
    for k, a in var.associations : k => a.route_table_key != null ? try(aws_route_table.rt[a.route_table_key].id, null) : a.route_table_id
  }

  main_association_route_table_ids = {
    for k, m in var.main_route_table_associations : k => m.route_table_key != null ? try(aws_route_table.rt[m.route_table_key].id, null) : m.route_table_id
  }

  propagation_route_table_ids = {
    for k, p in var.vpn_gateway_route_propagations : k => p.route_table_key != null ? try(aws_route_table.rt[p.route_table_key].id, null) : p.route_table_id
  }
}

resource "aws_route_table" "rt" {
  for_each = var.route_tables

  vpc_id = each.value.vpc_id

  tags = merge(each.value.tags, { Name = each.value.name })
}

resource "aws_route" "route" {
  for_each = var.routes

  route_table_id = local.route_route_table_ids[each.key]

  destination_cidr_block      = each.value.destination_cidr_block
  destination_ipv6_cidr_block = each.value.destination_ipv6_cidr_block
  destination_prefix_list_id  = each.value.destination_prefix_list_id

  carrier_gateway_id        = each.value.carrier_gateway_id
  core_network_arn          = each.value.core_network_arn
  egress_only_gateway_id    = each.value.egress_only_gateway_id
  gateway_id                = each.value.gateway_id
  local_gateway_id          = each.value.local_gateway_id
  nat_gateway_id            = each.value.nat_gateway_id
  network_interface_id      = each.value.network_interface_id
  transit_gateway_id        = each.value.transit_gateway_id
  vpc_endpoint_id           = each.value.vpc_endpoint_id
  vpc_peering_connection_id = each.value.vpc_peering_connection_id

  lifecycle {
    precondition {
      condition     = each.value.route_table_key == null ? true : contains(keys(var.route_tables), each.value.route_table_key)
      error_message = "route \"${each.key}\": route_table_key is not a key of the route_tables map."
    }
  }
}

resource "aws_route_table_association" "association" {
  for_each = var.associations

  route_table_id = local.association_route_table_ids[each.key]
  subnet_id      = each.value.subnet_id
  gateway_id     = each.value.gateway_id

  lifecycle {
    precondition {
      condition     = each.value.route_table_key == null ? true : contains(keys(var.route_tables), each.value.route_table_key)
      error_message = "association \"${each.key}\": route_table_key is not a key of the route_tables map."
    }
  }
}

resource "aws_main_route_table_association" "main" {
  for_each = var.main_route_table_associations

  vpc_id         = each.value.vpc_id
  route_table_id = local.main_association_route_table_ids[each.key]

  lifecycle {
    precondition {
      condition     = each.value.route_table_key == null ? true : contains(keys(var.route_tables), each.value.route_table_key)
      error_message = "main route table association \"${each.key}\": route_table_key is not a key of the route_tables map."
    }
  }
}

resource "aws_vpn_gateway_route_propagation" "propagation" {
  for_each = var.vpn_gateway_route_propagations

  route_table_id = local.propagation_route_table_ids[each.key]
  vpn_gateway_id = each.value.vpn_gateway_id

  lifecycle {
    precondition {
      condition     = each.value.route_table_key == null ? true : contains(keys(var.route_tables), each.value.route_table_key)
      error_message = "VPN gateway route propagation \"${each.key}\": route_table_key is not a key of the route_tables map."
    }
  }
}
