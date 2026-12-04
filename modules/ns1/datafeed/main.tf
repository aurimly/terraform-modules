terraform {
  required_providers {
    ns1 = {
      source  = "ns1-terraform/ns1"
      version = ">= 2.0.0"
    }
  }
}

resource "ns1_datafeed" "datafeed" {
  for_each = var.datafeeds

  source_id = each.value.source_id
  name      = each.value.name
  config    = each.value.config
}
