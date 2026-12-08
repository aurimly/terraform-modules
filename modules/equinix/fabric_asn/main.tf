terraform {
  required_providers {
    equinix = {
      source  = "equinix/equinix"
      version = ">= 5.4.0"
    }
  }
}

resource "equinix_fabric_asn" "asn" {
  for_each = var.asns

  type       = each.value.type
  number     = each.value.number
  rir_region = each.value.rir_region
  range      = each.value.range

  project = {
    project_id = each.value.project.project_id
  }

  location = each.value.location != null ? {
    metro_code = each.value.location.metro_code
  } : null

  ownership_challenge_details = each.value.ownership_challenge_details != null ? {
    type      = each.value.ownership_challenge_details.type
    signature = try(var.ownership_signatures[each.key], null)
  } : null
}
