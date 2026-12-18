terraform {
  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = ">= 5.30.0"
    }
  }
}

resource "cloudflare_web_analytics_site" "site" {
  for_each = var.sites

  account_id = coalesce(each.value.account_id, var.account_id)
  zone_tag   = each.value.zone_tag
  host       = each.value.host

  auto_install = each.value.auto_install
  enabled      = each.value.enabled
  lite         = each.value.lite

  lifecycle {
    precondition {
      condition     = (each.value.account_id != null && trimspace(each.value.account_id) != "") || trimspace(var.account_id) != ""
      error_message = "site \"${each.key}\" must set account_id, or the module-level account_id fallback must be set."
    }
  }
}
