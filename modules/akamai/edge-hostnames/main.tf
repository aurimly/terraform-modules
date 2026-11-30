terraform {
  required_providers {
    akamai = {
      source  = "akamai/akamai"
      version = ">= 12.0.0"
    }
  }
}

resource "akamai_edge_hostname" "edge_hostname" {
  for_each = var.edge_hostnames

  contract_id           = each.value.contract_id
  group_id              = each.value.group_id
  product_id            = each.value.product_id
  edge_hostname         = each.value.edge_hostname
  ip_behavior           = each.value.ip_behavior
  ttl                   = each.value.ttl
  status_update_email   = each.value.status_update_email
  certificate           = each.value.certificate
  use_cases             = each.value.use_cases
  https_service_binding = each.value.https_service_binding

  lifecycle {
    prevent_destroy = true
  }
}
