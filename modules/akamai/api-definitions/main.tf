terraform {
  required_version = ">= 1.9.0"

  required_providers {
    akamai = {
      source  = "akamai/akamai"
      version = ">= 12.0.0"
    }
  }
}

resource "akamai_apidefinitions_api" "api" {
  for_each = var.apis

  contract_id = each.value.contract_id
  group_id    = each.value.group_id
  api         = each.value.api

  lifecycle {
    prevent_destroy = true
  }
}

resource "akamai_apidefinitions_resource_operations" "operations" {
  for_each = var.resource_operations

  api_id              = try(tonumber(akamai_apidefinitions_api.api[each.value.api_key].id), each.value.api_id)
  resource_operations = each.value.resource_operations
}

resource "akamai_apidefinitions_activation" "activation" {
  for_each = var.activations

  api_id = try(tonumber(akamai_apidefinitions_api.api[each.value.api_key].id), each.value.api_id)
  version = try(coalesce(
    each.value.version,
    tonumber(akamai_apidefinitions_api.api[each.value.api_key].latest_version)
  ), each.value.version)
  network                   = each.value.network
  notes                     = each.value.notes
  notification_recipients   = each.value.notification_recipients
  auto_acknowledge_warnings = each.value.auto_acknowledge_warnings
}
