terraform {
  required_providers {
    ns1 = {
      source  = "ns1-terraform/ns1"
      version = ">= 2.0.0"
    }
  }
}

resource "ns1_datasource" "datasource" {
  for_each = var.datasources

  name       = each.value.name
  sourcetype = each.value.sourcetype
  config     = each.value.config
}
