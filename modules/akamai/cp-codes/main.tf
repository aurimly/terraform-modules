terraform {
  required_providers {
    akamai = {
      source  = "akamai/akamai"
      version = ">= 12.0.0"
    }
  }
}

resource "akamai_cp_code" "cp_code" {
  for_each = var.cp_codes

  name        = each.value.name
  contract_id = each.value.contract_id
  group_id    = each.value.group_id
  product_id  = each.value.product_id

  lifecycle {
    prevent_destroy = true
  }
}
