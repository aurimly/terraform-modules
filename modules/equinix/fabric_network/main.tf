terraform {
  required_providers {
    equinix = {
      source  = "equinix/equinix"
      version = ">= 5.0.0"
    }
  }
}

resource "equinix_fabric_network" "network" {
  for_each = var.networks

  name  = each.value.name
  type  = each.value.type
  scope = each.value.scope

  dynamic "location" {
    for_each = each.value.location != null ? [each.value.location] : []

    content {
      ibx        = location.value.ibx
      metro_code = location.value.metro_code
      metro_name = location.value.metro_name
      region     = location.value.region
    }
  }

  project {
    project_id = each.value.project.project_id
  }

  dynamic "notifications" {
    for_each = each.value.notifications

    content {
      type          = notifications.value.type
      emails        = notifications.value.emails
      send_interval = notifications.value.send_interval
    }
  }
}
