terraform {
  required_providers {
    akamai = {
      source  = "akamai/akamai"
      version = ">= 12.0.0"
    }
  }
}

resource "akamai_edgeworker" "edgeworker" {
  for_each = var.edgeworkers

  name             = each.value.name
  group_id         = each.value.group_id
  resource_tier_id = each.value.resource_tier_id
  local_bundle     = each.value.local_bundle

  lifecycle {
    prevent_destroy = true
  }
}

resource "akamai_edgeworkers_activation" "activation" {
  for_each = { for k, v in var.edgeworkers : k => v if v.activation != null }

  edgeworker_id = akamai_edgeworker.edgeworker[each.key].id
  network       = each.value.activation.network
  version       = akamai_edgeworker.edgeworker[each.key].version
  note          = each.value.activation.note
  auto_pin      = each.value.activation.auto_pin
}

resource "akamai_edgekv" "namespace" {
  for_each = var.edgekv_namespaces

  namespace_name       = each.value.namespace_name
  network              = each.value.network
  retention_in_seconds = each.value.retention_in_seconds
  group_id             = each.value.group_id
  geo_location         = each.value.geo_location

  lifecycle {
    prevent_destroy = true
  }
}

resource "akamai_edgekv_group_items" "group_items" {
  for_each = var.edgekv_groups

  namespace_name = akamai_edgekv.namespace[each.value.namespace_key].namespace_name
  network        = each.value.network
  group_name     = each.value.group_name
  items          = each.value.items

  lifecycle {
    precondition {
      condition     = lookup(var.edgekv_namespaces, each.value.namespace_key, null) != null
      error_message = "edgekv_groups \"${each.key}\": namespace_key \"${each.value.namespace_key}\" must be a key of var.edgekv_namespaces."
    }

    precondition {
      condition     = lookup(var.edgekv_namespaces, each.value.namespace_key, null) == null || each.value.network == var.edgekv_namespaces[each.value.namespace_key].network
      error_message = "edgekv_groups \"${each.key}\": network \"${each.value.network}\" must match the namespace's network (\"${lookup(var.edgekv_namespaces, each.value.namespace_key, null) == null ? "(unknown)" : var.edgekv_namespaces[each.value.namespace_key].network}\") — an EdgeKV namespace exists on one network."
    }
  }
}
