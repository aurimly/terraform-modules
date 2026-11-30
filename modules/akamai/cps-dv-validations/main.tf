terraform {
  required_providers {
    akamai = {
      source  = "akamai/akamai"
      version = ">= 12.0.0"
    }
  }
}

resource "akamai_cps_dv_validation" "validation" {
  for_each = var.validations

  enrollment_id                          = each.value.enrollment_id
  sans                                   = each.value.sans
  acknowledge_post_verification_warnings = each.value.acknowledge_post_verification_warnings
}
