terraform {
  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = ">= 5.0.0"
    }
  }
}

resource "cloudflare_zero_trust_gateway_policy" "policy" {
  for_each = var.policies

  account_id     = var.account_id
  name           = each.value.name
  action         = each.value.action
  description    = each.value.description
  precedence     = each.value.precedence
  enabled        = each.value.enabled
  filters        = each.value.filters
  traffic        = each.value.traffic
  identity       = each.value.identity
  device_posture = each.value.device_posture
  expiration     = each.value.expiration
  schedule       = each.value.schedule
  rule_settings  = each.value.rule_settings
}
