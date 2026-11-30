terraform {
  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = ">= 5.0.0"
    }
  }
}

resource "cloudflare_api_token" "token" {
  for_each = var.tokens

  name = each.value.name
  policies = [for p in each.value.policies : {
    effect = p.effect
    resources = jsonencode(merge(
      { for urn, v in p.resources : urn => v if !startswith(trimspace(v), "{") },
      { for urn, v in p.resources : urn => jsondecode(trimspace(v)) if startswith(trimspace(v), "{") },
    ))
    permission_groups = [for id in p.permission_groups : { id = id }]
  }]
  condition = each.value.condition == null ? null : (each.value.condition.request_ip == null ? null : {
    request_ip = {
      in     = each.value.condition.request_ip.in
      not_in = each.value.condition.request_ip.not_in
    }
  })
  expires_on = each.value.expires_on
  not_before = each.value.not_before
  status     = each.value.status
}
