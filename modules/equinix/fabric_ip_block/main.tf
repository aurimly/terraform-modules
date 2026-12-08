terraform {
  required_providers {
    equinix = {
      source  = "equinix/equinix"
      version = ">= 5.3.0"
    }
  }
}

resource "equinix_fabric_ip_block" "ip_block" {
  for_each = var.ip_blocks

  type          = each.value.type
  prefix        = each.value.prefix
  prefix_length = each.value.prefix_length

  project = {
    project_id = each.value.project.project_id
  }

  location = each.value.location != null ? {
    metro_code = each.value.location.metro_code
  } : null

  account = each.value.account != null ? {
    account_number = each.value.account.account_number
  } : null
}
