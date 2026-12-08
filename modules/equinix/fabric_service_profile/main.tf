terraform {
  required_providers {
    equinix = {
      source  = "equinix/equinix"
      version = ">= 5.0.0"
    }
  }
}

resource "equinix_fabric_service_profile" "service_profile" {
  for_each = var.service_profiles

  name           = each.value.name
  description    = each.value.description
  type           = each.value.type
  visibility     = each.value.visibility
  state          = each.value.state
  view_point     = each.value.view_point
  tags           = length(each.value.tags) > 0 ? each.value.tags : null
  allowed_emails = length(each.value.allowed_emails) > 0 ? each.value.allowed_emails : null

  dynamic "project" {
    for_each = each.value.project != null ? [each.value.project] : []

    content {
      project_id = project.value.project_id
    }
  }

  dynamic "notifications" {
    for_each = each.value.notifications

    content {
      type          = notifications.value.type
      emails        = notifications.value.emails
      send_interval = notifications.value.send_interval
    }
  }

  dynamic "access_point_type_configs" {
    for_each = each.value.access_point_type_configs

    content {
      type                             = access_point_type_configs.value.type
      allow_bandwidth_auto_approval    = access_point_type_configs.value.allow_bandwidth_auto_approval
      allow_bandwidth_upgrade          = access_point_type_configs.value.allow_bandwidth_upgrade
      allow_custom_bandwidth           = access_point_type_configs.value.allow_custom_bandwidth
      allow_remote_connections         = access_point_type_configs.value.allow_remote_connections
      bandwidth_alert_threshold        = access_point_type_configs.value.bandwidth_alert_threshold
      connection_label                 = access_point_type_configs.value.connection_label
      connection_redundancy_required   = access_point_type_configs.value.connection_redundancy_required
      enable_auto_generate_service_key = access_point_type_configs.value.enable_auto_generate_service_key
      selective_redundancy             = access_point_type_configs.value.selective_redundancy
      supported_bandwidths             = length(try(access_point_type_configs.value.supported_bandwidths, [])) > 0 ? access_point_type_configs.value.supported_bandwidths : null

      dynamic "api_config" {
        for_each = access_point_type_configs.value.api_config != null ? [access_point_type_configs.value.api_config] : []

        content {
          allow_over_subscription = api_config.value.allow_over_subscription
          api_available           = api_config.value.api_available
          bandwidth_from_api      = api_config.value.bandwidth_from_api
          equinix_managed_port    = api_config.value.equinix_managed_port
          equinix_managed_vlan    = api_config.value.equinix_managed_vlan
          integration_id          = api_config.value.integration_id
          over_subscription_limit = api_config.value.over_subscription_limit
        }
      }

      dynamic "authentication_key" {
        for_each = access_point_type_configs.value.authentication_key != null ? [access_point_type_configs.value.authentication_key] : []

        content {
          description = authentication_key.value.description
          label       = authentication_key.value.label
          required    = authentication_key.value.required
        }
      }

      dynamic "link_protocol_config" {
        for_each = access_point_type_configs.value.link_protocol_config != null ? [access_point_type_configs.value.link_protocol_config] : []

        content {
          encapsulation          = link_protocol_config.value.encapsulation
          encapsulation_strategy = link_protocol_config.value.encapsulation_strategy
          reuse_vlan_s_tag       = link_protocol_config.value.reuse_vlan_s_tag
        }
      }
    }
  }

  dynamic "custom_fields" {
    for_each = each.value.custom_fields

    content {
      label            = custom_fields.value.label
      data_type        = custom_fields.value.data_type
      required         = custom_fields.value.required
      description      = custom_fields.value.description
      options          = length(try(custom_fields.value.options, [])) > 0 ? custom_fields.value.options : null
      capture_in_email = custom_fields.value.capture_in_email
    }
  }

  dynamic "marketing_info" {
    for_each = each.value.marketing_info != null ? [each.value.marketing_info] : []

    content {
      logo      = marketing_info.value.logo
      promotion = marketing_info.value.promotion

      dynamic "process_step" {
        for_each = marketing_info.value.process_step

        content {
          title       = process_step.value.title
          sub_title   = process_step.value.sub_title
          description = process_step.value.description
        }
      }
    }
  }

  dynamic "metros" {
    for_each = each.value.metros

    content {
      code           = metros.value.code
      display_name   = metros.value.display_name
      ibxs           = length(try(metros.value.ibxs, [])) > 0 ? metros.value.ibxs : null
      in_trail       = metros.value.in_trail
      name           = metros.value.name
      seller_regions = length(try(metros.value.seller_regions, {})) > 0 ? metros.value.seller_regions : null
    }
  }

  dynamic "ports" {
    for_each = each.value.ports

    content {
      type                      = ports.value.type
      uuid                      = ports.value.uuid
      cross_connect_id          = ports.value.cross_connect_id
      seller_region             = ports.value.seller_region
      seller_region_description = ports.value.seller_region_description

      dynamic "location" {
        for_each = ports.value.location != null ? [ports.value.location] : []

        content {
          ibx        = location.value.ibx
          metro_code = location.value.metro_code
          metro_name = location.value.metro_name
          region     = location.value.region
        }
      }
    }
  }

  dynamic "virtual_devices" {
    for_each = each.value.virtual_devices

    content {
      type           = virtual_devices.value.type
      uuid           = virtual_devices.value.uuid
      interface_uuid = virtual_devices.value.interface_uuid

      dynamic "location" {
        for_each = virtual_devices.value.location != null ? [virtual_devices.value.location] : []

        content {
          ibx        = location.value.ibx
          metro_code = location.value.metro_code
          metro_name = location.value.metro_name
          region     = location.value.region
        }
      }
    }
  }
}
