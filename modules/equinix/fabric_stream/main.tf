terraform {
  required_providers {
    equinix = {
      source  = "equinix/equinix"
      version = ">= 5.0.0"
    }
  }
}

resource "equinix_fabric_stream" "stream" {
  for_each = var.streams

  name        = each.value.name
  description = each.value.description
  type        = each.value.type

  project = {
    project_id = each.value.project.project_id
  }
}

# Children are keyed "stream_key:child_key" (see the same trick in
# fabric_route_filter): the child stream_id has no RequiresReplace
# upstream, so without the composite key a parent change would patch
# nothing on the old stream and the child would silently never move.
# With it, a parent change is an honest destroy + create.

locals {
  subscription_keys = { for k, v in var.subscriptions : "${v.stream_key}:${k}" => k }
}

resource "equinix_fabric_stream_subscription" "subscription" {
  for_each = { for k, v in var.subscriptions : "${v.stream_key}:${k}" => v }

  stream_id   = equinix_fabric_stream.stream[each.value.stream_key].uuid
  name        = each.value.name
  description = each.value.description
  type        = each.value.type
  enabled     = each.value.enabled

  event_selector = each.value.event_selector != null ? {
    include = each.value.event_selector.include
    except  = each.value.event_selector.except
  } : null

  metric_selector = each.value.metric_selector != null ? {
    include = each.value.metric_selector.include
    except  = each.value.metric_selector.except
  } : null

  sink = {
    type                = each.value.sink.type
    uri                 = each.value.sink.uri
    host                = each.value.sink.host
    batch_enabled       = each.value.sink.batch_enabled
    batch_size_max      = each.value.sink.batch_size_max
    batch_wait_time_max = each.value.sink.batch_wait_time_max

    settings = each.value.sink.settings != null || try(var.subscription_secrets[local.subscription_keys[each.key]].application_key, null) != null ? {
      event_index     = try(each.value.sink.settings.event_index, null)
      metric_index    = try(each.value.sink.settings.metric_index, null)
      source          = try(each.value.sink.settings.source, null)
      event_uri       = try(each.value.sink.settings.event_uri, null)
      metric_uri      = try(each.value.sink.settings.metric_uri, null)
      format          = try(each.value.sink.settings.format, null)
      application_key = try(var.subscription_secrets[local.subscription_keys[each.key]].application_key, null)
    } : null

    credential = each.value.sink.credential != null ? {
      type            = each.value.sink.credential.type
      username        = each.value.sink.credential.username
      access_token    = try(var.subscription_secrets[local.subscription_keys[each.key]].access_token, null)
      api_key         = try(var.subscription_secrets[local.subscription_keys[each.key]].api_key, null)
      integration_key = try(var.subscription_secrets[local.subscription_keys[each.key]].integration_key, null)
      password        = try(var.subscription_secrets[local.subscription_keys[each.key]].password, null)
    } : null
  }
}

resource "equinix_fabric_stream_alert_rule" "alert_rule" {
  for_each = { for k, v in var.alert_rules : "${v.stream_key}:${k}" => v }

  stream_id   = equinix_fabric_stream.stream[each.value.stream_key].uuid
  name        = each.value.name
  description = each.value.description
  type        = each.value.type
  enabled     = each.value.enabled

  metric_selector = {
    include = each.value.metric_selector.include
  }

  resource_selector = {
    include = each.value.resource_selector.include
  }

  detection_method = {
    type               = each.value.detection_method.type
    operand            = each.value.detection_method.operand
    window_size        = each.value.detection_method.window_size
    warning_threshold  = each.value.detection_method.warning_threshold
    critical_threshold = each.value.detection_method.critical_threshold
  }
}

resource "equinix_fabric_stream_attachment" "attachment" {
  for_each = { for k, v in var.attachments : "${v.stream_key}:${k}" => v }

  stream_id = equinix_fabric_stream.stream[each.value.stream_key].uuid
  asset     = each.value.asset
  asset_id  = each.value.asset_id

  metrics_enabled = each.value.metrics_enabled
}
