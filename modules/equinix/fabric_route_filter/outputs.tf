output "route_filters" {
  description = "Map of route filter key => { uuid, state, type, not_matched_rule_action, rules_count, connections_count, href }. uuid is the import ID."
  value = { for k, f in equinix_fabric_route_filter.route_filter : k => {
    uuid                    = f.uuid
    state                   = f.state
    type                    = f.type
    not_matched_rule_action = f.not_matched_rule_action
    rules_count             = f.rules_count
    connections_count       = f.connections_count
    href                    = f.href
  } }
}

output "rules" {
  description = "Map of rule key => { uuid, state, type, prefix, prefix_match, action, href }, keyed by the same keys as var.rules. uuid is the rule's own id (rules cannot be imported)."
  value = { for k, v in var.rules : k => {
    uuid         = equinix_fabric_route_filter_rule.rule["${v.filter_key}:${k}"].uuid
    state        = equinix_fabric_route_filter_rule.rule["${v.filter_key}:${k}"].state
    type         = equinix_fabric_route_filter_rule.rule["${v.filter_key}:${k}"].type
    prefix       = equinix_fabric_route_filter_rule.rule["${v.filter_key}:${k}"].prefix
    prefix_match = equinix_fabric_route_filter_rule.rule["${v.filter_key}:${k}"].prefix_match
    action       = equinix_fabric_route_filter_rule.rule["${v.filter_key}:${k}"].action
    href         = equinix_fabric_route_filter_rule.rule["${v.filter_key}:${k}"].href
  } }
}

output "connection_attachments" {
  description = "Map of attachment key => { uuid, attachment_status, type, direction, href }. uuid is the attachment's own id (attachments cannot be imported)."
  value = { for k, a in equinix_fabric_connection_route_filter.attachment : k => {
    uuid              = a.uuid
    attachment_status = a.attachment_status
    type              = a.type
    direction         = a.direction
    href              = a.href
  } }
}
