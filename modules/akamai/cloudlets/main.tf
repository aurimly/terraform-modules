terraform {
  required_providers {
    akamai = {
      source  = "akamai/akamai"
      version = ">= 12.0.0"
    }
  }
}

resource "akamai_cloudlets_policy" "policy" {
  for_each = var.policies

  name              = each.value.name
  cloudlet_code     = each.value.cloudlet_code
  description       = each.value.description
  group_id          = each.value.group_id
  match_rule_format = each.value.match_rule_format
  match_rules       = each.value.match_rules
  is_shared         = each.value.is_shared

  lifecycle {
    prevent_destroy = true
  }
}

resource "akamai_cloudlets_policy_activation" "activation" {
  for_each = { for k, v in var.policies : k => v if v.activation != null }

  policy_id             = akamai_cloudlets_policy.policy[each.key].id
  network               = each.value.activation.network
  version               = akamai_cloudlets_policy.policy[each.key].version
  associated_properties = each.value.activation.associated_properties
}
