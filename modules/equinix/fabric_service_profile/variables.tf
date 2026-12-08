variable "service_profiles" {
  description = "Map of Equinix Fabric service profiles keyed by an arbitrary unique identifier. Each entry creates one equinix_fabric_service_profile (seller side). The uuids in ports and virtual_devices are existing Fabric objects passed by the consumer, not managed by this module."
  type = map(object({
    name           = string
    description    = string
    type           = string           # L2_PROFILE, L3_PROFILE, ECIA_PROFILE, ECMC_PROFILE, IA_PROFILE, IX_PROFILE
    visibility     = optional(string) # PUBLIC, PRIVATE (set explicitly — see the operational notes)
    state          = optional(string) # ACTIVE, PENDING_APPROVAL, DELETED, REJECTED (set ACTIVE explicitly — see the operational notes)
    view_point     = optional(string) # aSide, zSide (case-sensitive)
    tags           = optional(list(string), [])
    allowed_emails = optional(list(string), [])
    project = optional(object({
      project_id = string
    }))
    notifications = optional(list(object({
      type          = string # ALL, CONNECTION_APPROVAL, SALES_REP_NOTIFICATIONS, NOTIFICATIONS, BANDWIDTH_ALERT
      emails        = list(string)
      send_interval = optional(string)
    })), [])
    access_point_type_configs = optional(list(object({
      type                             = string # COLO, VD
      allow_bandwidth_auto_approval    = optional(bool)
      allow_bandwidth_upgrade          = optional(bool)
      allow_custom_bandwidth           = optional(bool)
      allow_remote_connections         = optional(bool)
      bandwidth_alert_threshold        = optional(number)
      connection_label                 = optional(string)
      connection_redundancy_required   = optional(bool)
      enable_auto_generate_service_key = optional(bool)
      selective_redundancy             = optional(bool)
      supported_bandwidths             = optional(list(number), [])
      api_config = optional(object({
        allow_over_subscription = optional(bool)
        api_available           = optional(bool)
        bandwidth_from_api      = optional(bool)
        equinix_managed_port    = optional(bool)
        equinix_managed_vlan    = optional(bool)
        integration_id          = optional(string)
        over_subscription_limit = optional(number)
      }))
      authentication_key = optional(object({
        description = optional(string)
        label       = optional(string)
        required    = optional(bool)
      }))
      link_protocol_config = optional(object({
        encapsulation          = optional(string) # UNTAGGED, DOT1Q, QINQ
        encapsulation_strategy = optional(string)
        reuse_vlan_s_tag       = optional(bool)
      }))
    })), [])
    custom_fields = optional(list(object({
      label            = string
      data_type        = string
      required         = bool
      description      = optional(string)
      options          = optional(list(string), [])
      capture_in_email = optional(bool)
    })), [])
    marketing_info = optional(object({
      logo      = optional(string)
      promotion = optional(bool)
      process_step = optional(list(object({
        title       = optional(string)
        sub_title   = optional(string)
        description = optional(string)
      })), [])
    }))
    metros = optional(list(object({
      code           = optional(string)
      display_name   = optional(string)
      ibxs           = optional(list(string), [])
      in_trail       = optional(bool)
      name           = optional(string)
      seller_regions = optional(map(string), {})
    })), [])
    ports = optional(list(object({
      type                      = string
      uuid                      = string
      cross_connect_id          = optional(string)
      seller_region             = optional(string)
      seller_region_description = optional(string)
      location = optional(object({
        ibx        = optional(string)
        metro_code = optional(string)
        metro_name = optional(string)
        region     = optional(string)
      }))
    })), [])
    virtual_devices = optional(list(object({
      type           = string
      uuid           = string
      interface_uuid = optional(string)
      location = optional(object({
        ibx        = optional(string)
        metro_code = optional(string)
        metro_name = optional(string)
        region     = optional(string)
      }))
    })), [])
  }))

  validation {
    condition     = alltrue([for p in var.service_profiles : contains(["L2_PROFILE", "L3_PROFILE", "ECIA_PROFILE", "ECMC_PROFILE", "IA_PROFILE", "IX_PROFILE"], p.type)])
    error_message = "type must be one of L2_PROFILE, L3_PROFILE, ECIA_PROFILE, ECMC_PROFILE, IA_PROFILE, IX_PROFILE (case-sensitive)."
  }

  validation {
    condition     = alltrue([for p in var.service_profiles : p.visibility == null || contains(["PUBLIC", "PRIVATE"], p.visibility)])
    error_message = "visibility must be PUBLIC or PRIVATE (case-sensitive)."
  }

  validation {
    condition     = alltrue([for p in var.service_profiles : p.state == null || contains(["ACTIVE", "PENDING_APPROVAL", "DELETED", "REJECTED"], p.state)])
    error_message = "state must be one of ACTIVE, PENDING_APPROVAL, DELETED, REJECTED (case-sensitive)."
  }

  validation {
    condition     = alltrue([for p in var.service_profiles : p.view_point == null || contains(["aSide", "zSide"], p.view_point)])
    error_message = "view_point must be aSide or zSide (case-sensitive)."
  }

  validation {
    condition     = alltrue([for p in var.service_profiles : alltrue([for n in p.notifications : alltrue([for e in n.emails : can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", e))])])])
    error_message = "notifications[].emails entries must look like email addresses."
  }

  validation {
    condition     = alltrue([for p in var.service_profiles : alltrue([for e in p.allowed_emails : can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", e))])])
    error_message = "allowed_emails entries must look like email addresses."
  }

  validation {
    condition     = alltrue([for p in var.service_profiles : alltrue([for c in p.access_point_type_configs : contains(["COLO", "VD"], c.type)])])
    error_message = "access_point_type_configs[].type must be COLO or VD (case-sensitive)."
  }
}
