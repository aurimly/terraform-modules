terraform {
  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = ">= 5.0.0"
    }
  }
}

resource "cloudflare_workers_cron_trigger" "trigger" {
  for_each = var.cron_triggers

  account_id  = coalesce(each.value.account_id, var.account_id)
  script_name = each.value.script_name
  schedules   = [for cron in each.value.schedules : { cron = cron }]

  lifecycle {
    precondition {
      condition     = (each.value.account_id != null && each.value.account_id != "") || var.account_id != ""
      error_message = "cron trigger \"${each.key}\" must set account_id, or the module-level account_id fallback must be set."
    }
  }
}
