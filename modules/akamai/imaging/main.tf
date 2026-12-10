terraform {
  required_version = ">= 1.9.0"

  required_providers {
    akamai = {
      source  = "akamai/akamai"
      version = ">= 12.0.0"
    }
  }
}

locals {
  policy_type = {
    for k, p in var.policies : k => (
      p.type != null ? p.type : try(var.policy_sets[p.policy_set_key].type, "UNKNOWN")
    )
  }

  image_policies = { for k, p in var.policies : k => p if local.policy_type[k] == "IMAGE" }
  video_policies = { for k, p in var.policies : k => p if local.policy_type[k] == "VIDEO" }
}

resource "akamai_imaging_policy_set" "policy_set" {
  for_each = var.policy_sets

  contract_id = each.value.contract_id
  name        = each.value.name
  region      = each.value.region
  type        = each.value.type

  lifecycle {
    prevent_destroy = true
  }
}

resource "akamai_imaging_policy_image" "policy" {
  for_each = local.image_policies

  policy_id    = each.value.policy_id
  policyset_id = try(akamai_imaging_policy_set.policy_set[each.value.policy_set_key].id, each.value.policyset_id)
  contract_id = replace(coalesce(
    each.value.contract_id,
    try(var.policy_sets[each.value.policy_set_key].contract_id, null)
  ), "/^ctr_/", "")
  json                   = each.value.json
  activate_on_production = each.value.activate_on_production
}

resource "akamai_imaging_policy_video" "policy" {
  for_each = local.video_policies

  policy_id    = each.value.policy_id
  policyset_id = try(akamai_imaging_policy_set.policy_set[each.value.policy_set_key].id, each.value.policyset_id)
  contract_id = replace(coalesce(
    each.value.contract_id,
    try(var.policy_sets[each.value.policy_set_key].contract_id, null)
  ), "/^ctr_/", "")
  json                   = each.value.json
  activate_on_production = each.value.activate_on_production
}
