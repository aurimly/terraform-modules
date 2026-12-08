terraform {
  required_providers {
    equinix = {
      source  = "equinix/equinix"
      version = ">= 5.4.0"
    }
  }
}

resource "equinix_fabric_internet_access_service" "internet_access_service" {
  for_each = var.internet_access_services

  name             = each.value.name
  type             = each.value.type
  bandwidth        = each.value.bandwidth
  bandwidth_commit = each.value.bandwidth_commit

  project = {
    project_id = each.value.project.project_id
  }

  account = {
    account_number = each.value.account.account_number
  }

  billing = {
    type = each.value.billing.type
  }

  order = each.value.order != null ? {
    purchase_order_number = each.value.order.purchase_order_number
  } : null

  routing_protocol = {
    type = each.value.routing_protocol.type
    connections = [
      for c in each.value.routing_protocol.connections : {
        uuid = c.uuid
        peering_ipv4 = c.peering_ipv4 != null ? {
          equinix_peer_ip = c.peering_ipv4.equinix_peer_ip
          equinix_vrrp_ip = c.peering_ipv4.equinix_vrrp_ip
        } : null
        peering_ipv6 = c.peering_ipv6 != null ? {
          equinix_peer_ip = c.peering_ipv6.equinix_peer_ip
          equinix_vrrp_ip = c.peering_ipv6.equinix_vrrp_ip
        } : null
      }
    ]
    customer_routes = length(each.value.routing_protocol.customer_routes) > 0 ? [
      for r in each.value.routing_protocol.customer_routes : {
        ip_block = {
          uuid = r.ip_block.uuid
        }
      }
    ] : null
    export_policy      = each.value.routing_protocol.export_policy
    asn                = each.value.routing_protocol.asn != null ? { uuid = each.value.routing_protocol.asn.uuid } : null
    customer_asn       = each.value.routing_protocol.customer_asn
    customer_asn_range = each.value.routing_protocol.customer_asn_range
    bgp_auth_key       = try(var.bgp_auth_keys[each.key], null)
  }

  timeouts = each.value.timeouts != null ? {
    delete = each.value.timeouts.delete
  } : null
}
