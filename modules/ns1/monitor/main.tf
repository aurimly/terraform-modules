terraform {
  required_providers {
    ns1 = {
      source  = "ns1-terraform/ns1"
      version = ">= 2.0.0"
    }
  }
}

resource "ns1_monitoringjob" "monitor" {
  for_each = var.monitors

  name            = each.value.name
  job_type        = each.value.job_type
  regions         = each.value.regions
  frequency       = each.value.frequency
  config          = each.value.config
  active          = each.value.active
  rapid_recheck   = each.value.rapid_recheck
  policy          = each.value.policy
  mute            = each.value.mute
  notes           = each.value.notes
  notify_delay    = each.value.notify_delay
  notify_repeat   = each.value.notify_repeat
  notify_failback = each.value.notify_failback
  notify_regional = each.value.notify_regional
  notify_list     = each.value.notify_list

  dynamic "rules" {
    for_each = each.value.rules

    content {
      key        = rules.value.key
      comparison = rules.value.comparison
      value      = rules.value.value
    }
  }

  lifecycle {
    precondition {
      condition     = contains(["all", "one", "quorum"], each.value.policy)
      error_message = "monitor \"${each.key}\" policy must be one of: all, one, quorum."
    }
  }
}
