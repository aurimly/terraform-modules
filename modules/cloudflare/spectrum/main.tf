terraform {
  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = ">= 5.0.0"
    }
  }
}

resource "cloudflare_spectrum_application" "applications" {
  for_each = var.applications

  zone_id  = coalesce(each.value.zone_id, var.zone_id)
  protocol = each.value.protocol

  dns = {
    name = each.value.dns.name
    type = each.value.dns.type
  }

  origin_direct      = each.value.origin_direct
  origin_dns         = each.value.origin_dns
  origin_port        = each.value.origin_port
  origin_worker_id   = each.value.origin_worker_id
  virtual_network_id = each.value.virtual_network_id
  traffic_type       = each.value.traffic_type
  tls                = each.value.tls
  proxy_protocol     = each.value.proxy_protocol
  argo_smart_routing = each.value.argo_smart_routing
  ip_firewall        = each.value.ip_firewall
  edge_ips           = each.value.edge_ips

  lifecycle {
    precondition {
      condition     = (each.value.zone_id != null && each.value.zone_id != "") || var.zone_id != ""
      error_message = "application \"${each.key}\" must set zone_id, or the module-level zone_id fallback must be set."
    }

    precondition {
      condition     = try(length(each.value.origin_direct), 0) > 0 || each.value.origin_dns != null || each.value.origin_worker_id != null
      error_message = "application \"${each.key}\" needs at least one origin source — set origin_direct, origin_dns or origin_worker_id."
    }

    precondition {
      condition = each.value.origin_worker_id == null || (
        each.value.origin_direct == null &&
        each.value.origin_dns == null &&
        each.value.origin_port == null &&
        each.value.proxy_protocol == null &&
        each.value.argo_smart_routing == null
      )
      error_message = "application \"${each.key}\" sets origin_worker_id, which is mutually exclusive with origin_direct, origin_dns, origin_port, proxy_protocol and argo_smart_routing (the provider documents this exclusivity for Spectrum-for-Workers origins; the provider enforces none of it in code)."
    }

    precondition {
      condition     = each.value.origin_port == null || can(tonumber(each.value.origin_port)) || can(regex("^[0-9]+-[0-9]+$", tostring(each.value.origin_port)))
      error_message = "application \"${each.key}\": origin_port must be a single port number or a range string like \"1000-2000\"."
    }
  }
}
