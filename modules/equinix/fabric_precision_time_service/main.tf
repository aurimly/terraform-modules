terraform {
  required_providers {
    equinix = {
      source  = "equinix/equinix"
      version = ">= 5.0.0"
    }
  }
}

resource "equinix_fabric_precision_time_service" "precision_time_service" {
  for_each = var.precision_time_services

  type = each.value.type
  name = each.value.name

  package = {
    code = each.value.package.code
  }

  connections = [for c in each.value.connections : { uuid = c.uuid }]

  ipv4 = {
    primary         = each.value.ipv4.primary
    secondary       = each.value.ipv4.secondary
    network_mask    = each.value.ipv4.network_mask
    default_gateway = each.value.ipv4.default_gateway
  }

  ntp_advanced_configuration = length(each.value.ntp_advanced_configuration) > 0 ? [
    for n in each.value.ntp_advanced_configuration : {
      type       = n.type
      key_number = n.key_number
      key        = try(var.ntp_keys[each.key][tostring(n.key_number)], null)
    }
  ] : null

  ptp_advanced_configuration = each.value.ptp_advanced_configuration != null ? {
    time_scale             = each.value.ptp_advanced_configuration.time_scale
    domain                 = each.value.ptp_advanced_configuration.domain
    priority1              = each.value.ptp_advanced_configuration.priority1
    priority2              = each.value.ptp_advanced_configuration.priority2
    log_announce_interval  = each.value.ptp_advanced_configuration.log_announce_interval
    log_sync_interval      = each.value.ptp_advanced_configuration.log_sync_interval
    log_delay_req_interval = each.value.ptp_advanced_configuration.log_delay_req_interval
    transport_mode         = each.value.ptp_advanced_configuration.transport_mode
    grant_time             = each.value.ptp_advanced_configuration.grant_time
  } : null

  timeouts = each.value.timeouts != null ? {
    create = each.value.timeouts.create
  } : null

  lifecycle {
    precondition {
      condition = alltrue([
        for n in each.value.ntp_advanced_configuration :
        nonsensitive(contains(keys(lookup(var.ntp_keys, each.key, {})), tostring(n.key_number)))
      ])
      error_message = "every ntp_advanced_configuration entry needs a key in ntp_keys[<service key>][<key_number>]."
    }
  }
}
