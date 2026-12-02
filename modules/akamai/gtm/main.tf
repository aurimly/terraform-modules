terraform {
  required_providers {
    akamai = {
      source  = "akamai/akamai"
      version = ">= 12.0.0"
    }
  }
}

locals {
  dc_ids        = { for k, d in akamai_gtm_datacenter.datacenter : k => d.datacenter_id }
  dc_key_exists = { for k in keys(local.dc_ids) : k => true }

  property_traffic_targets = {
    for pk, prop in var.properties :
    pk => [
      for tt in(prop.traffic_targets == null ? [] : prop.traffic_targets) : {
        datacenter_id = try(coalesce(try(lookup(local.dc_ids, tt.datacenter_key, null), null), tt.datacenter_id), null)
        enabled       = tt.enabled
        weight        = tt.weight
        servers       = tt.servers
        handout_cname = tt.handout_cname
        precedence    = tt.precedence
      }
    ]
  }

  resource_instances = {
    for rk, res in var.resources :
    rk => [
      for ri in(res.resource_instances == null ? [] : res.resource_instances) : {
        datacenter_id           = try(coalesce(try(lookup(local.dc_ids, ri.datacenter_key, null), null), ri.datacenter_id), null)
        use_default_load_object = ri.use_default_load_object
        load_object             = ri.load_object
        load_object_port        = ri.load_object_port
        load_servers            = ri.load_servers
      }
    ]
  }
}

resource "akamai_gtm_domain" "domain" {
  name     = var.domain.name
  type     = var.domain.type
  contract = var.domain.contract
  group    = var.domain.group

  comment                        = var.domain.comment
  cname_coalescing_enabled       = var.domain.cname_coalescing_enabled
  default_error_penalty          = var.domain.default_error_penalty
  default_timeout_penalty        = var.domain.default_timeout_penalty
  email_notification_list        = var.domain.email_notification_list
  end_user_mapping_enabled       = var.domain.end_user_mapping_enabled
  load_feedback                  = var.domain.load_feedback
  load_imbalance_percentage      = var.domain.load_imbalance_percentage
  default_ssl_client_certificate = var.domain.default_ssl_client_certificate
  default_ssl_client_private_key = var.domain.default_ssl_client_private_key
  sign_and_serve                 = var.domain.sign_and_serve
  sign_and_serve_algorithm       = var.domain.sign_and_serve_algorithm
  wait_on_complete               = var.domain.wait_on_complete

  lifecycle {
    prevent_destroy = true
  }
}

resource "akamai_gtm_datacenter" "datacenter" {
  for_each = var.datacenters

  domain   = akamai_gtm_domain.domain.name
  nickname = each.value.nickname

  clone_of                          = each.value.clone_of
  city                              = each.value.city
  state_or_province                 = each.value.state_or_province
  country                           = each.value.country
  continent                         = each.value.continent
  latitude                          = each.value.latitude
  longitude                         = each.value.longitude
  cloud_server_host_header_override = each.value.cloud_server_host_header_override
  cloud_server_targeting            = each.value.cloud_server_targeting
  wait_on_complete                  = each.value.wait_on_complete

  dynamic "default_load_object" {
    for_each = each.value.default_load_object != null ? [each.value.default_load_object] : []
    content {
      load_object      = default_load_object.value.load_object
      load_object_port = default_load_object.value.load_object_port
      load_servers     = default_load_object.value.load_servers
    }
  }
}

resource "akamai_gtm_property" "property" {
  for_each = var.properties

  domain = akamai_gtm_domain.domain.name
  name   = each.value.name
  type   = each.value.type

  score_aggregation_type = each.value.score_aggregation_type
  handout_limit          = each.value.handout_limit
  handout_mode           = each.value.handout_mode

  ipv6                        = each.value.ipv6
  dynamic_ttl                 = each.value.dynamic_ttl
  failover_delay              = each.value.failover_delay
  failback_delay              = each.value.failback_delay
  ghost_demand_reporting      = each.value.ghost_demand_reporting
  load_imbalance_percentage   = each.value.load_imbalance_percentage
  map_name                    = each.value.map_name
  backup_cname                = each.value.backup_cname
  backup_ip                   = each.value.backup_ip
  balance_by_download_score   = each.value.balance_by_download_score
  comments                    = each.value.comments
  cname                       = each.value.cname
  health_max                  = each.value.health_max
  health_multiplier           = each.value.health_multiplier
  health_threshold            = each.value.health_threshold
  max_unreachable_penalty     = each.value.max_unreachable_penalty
  min_live_fraction           = each.value.min_live_fraction
  stickiness_bonus_constant   = each.value.stickiness_bonus_constant
  stickiness_bonus_percentage = each.value.stickiness_bonus_percentage
  unreachable_threshold       = each.value.unreachable_threshold
  use_computed_targets        = each.value.use_computed_targets
  wait_on_complete            = each.value.wait_on_complete

  dynamic "traffic_target" {
    for_each = local.property_traffic_targets[each.key]
    content {
      datacenter_id = traffic_target.value.datacenter_id
      enabled       = traffic_target.value.enabled
      weight        = traffic_target.value.weight
      servers       = traffic_target.value.servers
      handout_cname = traffic_target.value.handout_cname
      precedence    = traffic_target.value.precedence
    }
  }

  dynamic "liveness_test" {
    for_each = each.value.liveness_tests == null ? [] : each.value.liveness_tests
    content {
      name                             = liveness_test.value.name
      test_interval                    = liveness_test.value.test_interval
      test_object_protocol             = liveness_test.value.test_object_protocol
      test_timeout                     = liveness_test.value.test_timeout
      test_object                      = liveness_test.value.test_object
      test_object_port                 = liveness_test.value.test_object_port
      test_object_username             = liveness_test.value.test_object_username
      test_object_password             = liveness_test.value.test_object_password
      http_method                      = liveness_test.value.http_method
      http_request_body                = liveness_test.value.http_request_body
      http_error3xx                    = liveness_test.value.http_error3xx
      http_error4xx                    = liveness_test.value.http_error4xx
      http_error5xx                    = liveness_test.value.http_error5xx
      answers_required                 = liveness_test.value.answers_required
      resource_type                    = liveness_test.value.resource_type
      recursion_requested              = liveness_test.value.recursion_requested
      request_string                   = liveness_test.value.request_string
      response_string                  = liveness_test.value.response_string
      disabled                         = liveness_test.value.disabled
      disable_nonstandard_port_warning = liveness_test.value.disable_nonstandard_port_warning
      error_penalty                    = liveness_test.value.error_penalty
      timeout_penalty                  = liveness_test.value.timeout_penalty
      peer_certificate_verification    = liveness_test.value.peer_certificate_verification
      pre_2023_security_posture        = liveness_test.value.pre_2023_security_posture
      ssl_client_certificate           = liveness_test.value.ssl_client_certificate
      ssl_client_private_key           = liveness_test.value.ssl_client_private_key
      alternate_ca_certificates        = liveness_test.value.alternate_ca_certificates

      dynamic "http_header" {
        for_each = liveness_test.value.http_headers == null ? [] : liveness_test.value.http_headers
        content {
          name  = http_header.value.name
          value = http_header.value.value
        }
      }
    }
  }

  dynamic "static_rr_set" {
    for_each = each.value.static_rr_set == null ? [] : each.value.static_rr_set
    content {
      type  = static_rr_set.value.type
      ttl   = static_rr_set.value.ttl
      rdata = static_rr_set.value.rdata
    }
  }

  dynamic "state_change_notification_webhook" {
    for_each = each.value.state_change_notification_webhook != null ? [each.value.state_change_notification_webhook] : []
    content {
      format = state_change_notification_webhook.value.format
      url    = state_change_notification_webhook.value.url
    }
  }

  lifecycle {
    prevent_destroy = true

    precondition {
      condition = ((lower(each.value.type) == "static" && (each.value.traffic_targets == null || length(each.value.traffic_targets) == 0)) ||
      (lower(each.value.type) != "static" && each.value.traffic_targets != null && length(each.value.traffic_targets) > 0))
      error_message = "property \"${each.key}\" (type \"${each.value.type}\"): static properties must not have traffic targets; every other type requires at least one."
    }

    precondition {
      condition = alltrue([
        for tt in(each.value.traffic_targets == null ? [] : each.value.traffic_targets) :
        tt.datacenter_key == null ? true : try(lookup(local.dc_key_exists, tt.datacenter_key, false), false)
      ])
      error_message = "property \"${each.key}\": unknown datacenter_key(s) \"${join(", ", [
        for tt in(each.value.traffic_targets == null ? [] : each.value.traffic_targets) :
        tt.datacenter_key != null && !try(lookup(local.dc_key_exists, tt.datacenter_key, false), false) ? tt.datacenter_key : "<ok>"
      ])}\" — datacenter_key must name an entry of var.datacenters, even when a raw datacenter_id is also set."
    }

    precondition {
      condition = alltrue([
        for tt in(each.value.traffic_targets == null ? [] : each.value.traffic_targets) :
        tt.datacenter_key != null || tt.datacenter_id != null
      ])
      error_message = "property \"${each.key}\": every traffic target must resolve to a datacenter — set datacenter_key (a key of var.datacenters) or an external datacenter_id (targets: ${join(", ", [
        for tt in(each.value.traffic_targets == null ? [] : each.value.traffic_targets) :
        tt.datacenter_key != null ? "key:${tt.datacenter_key}" : tt.datacenter_id != null ? "id:${tt.datacenter_id}" : "<unset>"
      ])})."
    }
  }
}

resource "akamai_gtm_resource" "gtm_resource" {
  for_each = var.resources

  domain = akamai_gtm_domain.domain.name
  name   = each.value.name
  type   = each.value.type

  aggregation_type               = each.value.aggregation_type
  host_header                    = each.value.host_header
  least_squares_decay            = each.value.least_squares_decay
  upper_bound                    = each.value.upper_bound
  description                    = each.value.description
  leader_string                  = each.value.leader_string
  constrained_property           = each.value.constrained_property
  load_imbalance_percentage      = each.value.load_imbalance_percentage
  max_u_multiplicative_increment = each.value.max_u_multiplicative_increment
  decay_rate                     = each.value.decay_rate

  dynamic "resource_instance" {
    for_each = local.resource_instances[each.key]
    content {
      datacenter_id           = resource_instance.value.datacenter_id
      use_default_load_object = resource_instance.value.use_default_load_object
      load_object             = resource_instance.value.load_object
      load_object_port        = resource_instance.value.load_object_port
      load_servers            = resource_instance.value.load_servers
    }
  }

  lifecycle {
    precondition {
      condition = alltrue([
        for ri in(each.value.resource_instances == null ? [] : each.value.resource_instances) :
        ri.datacenter_key == null ? true : try(lookup(local.dc_key_exists, ri.datacenter_key, false), false)
      ])
      error_message = "resource \"${each.key}\": unknown datacenter_key(s) \"${join(", ", [
        for ri in(each.value.resource_instances == null ? [] : each.value.resource_instances) :
        ri.datacenter_key != null && !try(lookup(local.dc_key_exists, ri.datacenter_key, false), false) ? ri.datacenter_key : "<ok>"
      ])}\" — datacenter_key must name an entry of var.datacenters, even when a raw datacenter_id is also set."
    }

    precondition {
      condition = alltrue([
        for ri in(each.value.resource_instances == null ? [] : each.value.resource_instances) :
        ri.datacenter_key != null || ri.datacenter_id != null
      ])
      error_message = "resource \"${each.key}\": every resource instance must resolve to a datacenter — set datacenter_key (a key of var.datacenters) or an external datacenter_id."
    }
  }
}
