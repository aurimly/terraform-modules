terraform {
  required_providers {
    equinix = {
      source  = "equinix/equinix"
      version = ">= 5.0.0"
    }
  }
}

resource "equinix_fabric_route_filter" "route_filter" {
  for_each = var.route_filters

  name        = each.value.name
  type        = each.value.type
  description = each.value.description

  project {
    project_id = each.value.project.project_id
  }
}

# Rules are keyed by "filter_key:rule_key": the rule resource's
# route_filter_id has no ForceNew upstream, so without the composite key
# a parent change would patch nothing on the old filter and the rule
# would silently never move. With it, a parent change is an honest
# destroy + create.
resource "equinix_fabric_route_filter_rule" "rule" {
  for_each = { for k, v in var.rules : "${v.filter_key}:${k}" => v }

  route_filter_id = equinix_fabric_route_filter.route_filter[each.value.filter_key].uuid
  name            = each.value.name
  prefix          = each.value.prefix
  prefix_match    = each.value.prefix_match
  description     = each.value.description
}

resource "equinix_fabric_connection_route_filter" "attachment" {
  for_each = var.connection_attachments

  route_filter_id = equinix_fabric_route_filter.route_filter[each.value.filter_key].uuid
  connection_id   = each.value.connection_id
  direction       = each.value.direction
}
