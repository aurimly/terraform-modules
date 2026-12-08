output "streams" {
  description = "Map of stream key => { uuid, id, state, href, assets_count, stream_subscriptions_count }. `uuid` is the import ID and what the child resources reference internally."
  value = { for k, s in equinix_fabric_stream.stream : k => {
    uuid                       = s.uuid
    id                         = s.id
    state                      = s.state
    href                       = s.href
    assets_count               = s.assets_count
    stream_subscriptions_count = s.stream_subscriptions_count
  } }
}

output "subscriptions" {
  description = "Map of subscription key => { uuid, state, href }, keyed by the same keys as var.subscriptions. uuid is the subscription's own id; a child import cannot refresh without the parent stream."
  value = { for k, v in var.subscriptions : k => {
    uuid  = equinix_fabric_stream_subscription.subscription["${v.stream_key}:${k}"].uuid
    state = equinix_fabric_stream_subscription.subscription["${v.stream_key}:${k}"].state
    href  = equinix_fabric_stream_subscription.subscription["${v.stream_key}:${k}"].href
  } }
}

output "alert_rules" {
  description = "Map of alert rule key => { uuid, state, href }, keyed by the same keys as var.alert_rules. uuid is the alert rule's own id; a child import cannot refresh without the parent stream."
  value = { for k, v in var.alert_rules : k => {
    uuid  = equinix_fabric_stream_alert_rule.alert_rule["${v.stream_key}:${k}"].uuid
    state = equinix_fabric_stream_alert_rule.alert_rule["${v.stream_key}:${k}"].state
    href  = equinix_fabric_stream_alert_rule.alert_rule["${v.stream_key}:${k}"].href
  } }
}

output "attachments" {
  description = "Map of attachment key => { uuid, attachment_status, type, href }, keyed by the same keys as var.attachments. uuid is the attachment's own id; a child import cannot refresh without the parent stream and asset."
  value = { for k, v in var.attachments : k => {
    uuid              = equinix_fabric_stream_attachment.attachment["${v.stream_key}:${k}"].uuid
    attachment_status = equinix_fabric_stream_attachment.attachment["${v.stream_key}:${k}"].attachment_status
    type              = equinix_fabric_stream_attachment.attachment["${v.stream_key}:${k}"].type
    href              = equinix_fabric_stream_attachment.attachment["${v.stream_key}:${k}"].href
  } }
}
