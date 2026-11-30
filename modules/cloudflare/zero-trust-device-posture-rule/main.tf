terraform {
  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = ">= 5.0.0"
    }
  }
}

resource "cloudflare_zero_trust_device_posture_rule" "rule" {
  for_each = var.rules

  account_id  = var.account_id
  name        = each.value.name
  type        = each.value.type
  description = each.value.description
  schedule    = each.value.schedule
  expiration  = each.value.expiration
  input       = each.value.input
  match       = each.value.match
}
