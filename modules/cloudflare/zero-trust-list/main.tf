terraform {
  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = ">= 5.0.0"
    }
  }
}

resource "cloudflare_zero_trust_list" "list" {
  for_each = var.lists

  account_id  = var.account_id
  name        = each.value.name
  type        = each.value.type
  description = each.value.description
  items       = each.value.items
}
