variable "domain" {
  description = "The GTM domain managed by this module — one object, one domain per module instance. The domain name and contract/group are required; contract and group are deliberately required unconditionally (the provider needs them on create and on name change)."
  type = object({
    name                           = string
    type                           = string
    contract                       = string
    group                          = string
    comment                        = optional(string)
    cname_coalescing_enabled       = optional(bool)
    default_error_penalty          = optional(number)
    default_timeout_penalty        = optional(number)
    email_notification_list        = optional(set(string))
    end_user_mapping_enabled       = optional(bool)
    load_feedback                  = optional(bool)
    load_imbalance_percentage      = optional(number)
    default_ssl_client_certificate = optional(string)
    default_ssl_client_private_key = optional(string)
    sign_and_serve                 = optional(bool)
    sign_and_serve_algorithm       = optional(string)
    wait_on_complete               = optional(bool)
  })

  validation {
    condition     = length(trimspace(var.domain.name)) > 0
    error_message = "domain.name must not be empty or whitespace; it is the domain's API identifier."
  }

  validation {
    condition     = contains(["basic", "full", "weighted", "static", "failover-only"], lower(var.domain.type))
    error_message = "domain.type must be one of basic, full, weighted, static or failover-only (case-insensitive — any case is accepted, matching the provider)."
  }

  validation {
    condition = var.domain.sign_and_serve_algorithm == null || contains(
      ["ECDSA_P256_SHA256", "ECDSA_P384_SHA384", "ED448", "ED25519", "RSA_SHA1", "RSA_SHA256", "RSA_SHA512"],
      var.domain.sign_and_serve_algorithm
    )
    error_message = "domain.sign_and_serve_algorithm must be one of ECDSA_P256_SHA256, ECDSA_P384_SHA384, ED448, ED25519, RSA_SHA1, RSA_SHA256 or RSA_SHA512 (case-sensitive — the documented values; the provider does not validate it itself)."
  }
}

variable "datacenters" {
  description = "Map of GTM datacenters in the module's domain, keyed by an arbitrary unique identifier. Properties and resources reference them by these keys through datacenter_key. nickname is required module-side: the provider reads it unconditionally at create even though the schema marks it optional."
  type = map(object({
    nickname                          = string
    clone_of                          = optional(number)
    city                              = optional(string)
    state_or_province                 = optional(string)
    country                           = optional(string)
    continent                         = optional(string)
    latitude                          = optional(number)
    longitude                         = optional(number)
    cloud_server_host_header_override = optional(string)
    cloud_server_targeting            = optional(string)
    default_load_object = optional(object({
      load_object      = string
      load_object_port = optional(number)
      load_servers     = optional(list(string))
    }))
    wait_on_complete = optional(bool)
  }))

  validation {
    condition     = alltrue([for d in var.datacenters : length(trimspace(d.nickname)) > 0])
    error_message = "nickname must not be empty or whitespace — the provider reads it unconditionally when creating a datacenter."
  }

  default = {}
}

variable "properties" {
  description = "Map of GTM properties in the module's domain, keyed by an arbitrary unique identifier. Each traffic target resolves its datacenter through datacenter_key (a key of var.datacenters — wins when both are set) or a raw external datacenter_id. Non-static property types require at least one traffic target; static properties must not have any (validated)."
  type = map(object({
    name                        = string
    type                        = string
    score_aggregation_type      = string
    handout_limit               = number
    handout_mode                = string
    ipv6                        = optional(bool)
    dynamic_ttl                 = optional(number)
    failover_delay              = optional(number)
    failback_delay              = optional(number)
    ghost_demand_reporting      = optional(bool)
    load_imbalance_percentage   = optional(number)
    map_name                    = optional(string)
    backup_cname                = optional(string)
    backup_ip                   = optional(string)
    balance_by_download_score   = optional(bool)
    comments                    = optional(string)
    cname                       = optional(string)
    health_max                  = optional(number)
    health_multiplier           = optional(number)
    health_threshold            = optional(number)
    max_unreachable_penalty     = optional(number)
    min_live_fraction           = optional(number)
    stickiness_bonus_constant   = optional(number)
    stickiness_bonus_percentage = optional(number)
    unreachable_threshold       = optional(number)
    use_computed_targets        = optional(bool)
    wait_on_complete            = optional(bool)
    traffic_targets = optional(list(object({
      datacenter_key = optional(string)
      datacenter_id  = optional(number)
      enabled        = optional(bool)
      weight         = optional(number)
      servers        = optional(set(string))
      handout_cname  = optional(string)
      precedence     = optional(number)
    })))
    liveness_tests = optional(list(object({
      name                             = string
      test_interval                    = number
      test_object_protocol             = string
      test_timeout                     = number
      test_object                      = optional(string)
      test_object_port                 = optional(number)
      test_object_username             = optional(string)
      test_object_password             = optional(string)
      http_method                      = optional(string)
      http_request_body                = optional(string)
      http_headers                     = optional(list(object({ name = string, value = string })))
      http_error3xx                    = optional(bool)
      http_error4xx                    = optional(bool)
      http_error5xx                    = optional(bool)
      answers_required                 = optional(bool)
      resource_type                    = optional(string)
      recursion_requested              = optional(bool)
      request_string                   = optional(string)
      response_string                  = optional(string)
      disabled                         = optional(bool)
      disable_nonstandard_port_warning = optional(bool)
      error_penalty                    = optional(number)
      timeout_penalty                  = optional(number)
      peer_certificate_verification    = optional(bool)
      pre_2023_security_posture        = optional(bool)
      ssl_client_certificate           = optional(string)
      ssl_client_private_key           = optional(string)
      alternate_ca_certificates        = optional(list(string))
    })))
    static_rr_set = optional(list(object({
      type  = string
      ttl   = number
      rdata = list(string)
    })))
    state_change_notification_webhook = optional(object({
      format = string
      url    = string
    }))
  }))

  validation {
    condition     = alltrue([for p in var.properties : length(trimspace(p.name)) > 0])
    error_message = "name must not be empty or whitespace; it is the property's API identifier (renaming recreates the property)."
  }

  validation {
    condition     = alltrue([for p in var.properties : p.dynamic_ttl == null || p.dynamic_ttl >= 30 && p.dynamic_ttl <= 3600])
    error_message = "dynamic_ttl must be between 30 and 3600 seconds."
  }

  default = {}
}

variable "resources" {
  description = "Map of GTM resources in the module's domain, keyed by an arbitrary unique identifier. Each resource instance resolves its datacenter through datacenter_key (a key of var.datacenters — wins when both are set) or a raw external datacenter_id. resource type and aggregation_type have no provider-side enum; see the README for the documented values."
  type = map(object({
    name                           = string
    type                           = string
    aggregation_type               = string
    host_header                    = optional(string)
    least_squares_decay            = optional(number)
    upper_bound                    = optional(number)
    description                    = optional(string)
    leader_string                  = optional(string)
    constrained_property           = optional(string)
    load_imbalance_percentage      = optional(number)
    max_u_multiplicative_increment = optional(number)
    decay_rate                     = optional(number)
    resource_instances = optional(list(object({
      datacenter_key          = optional(string)
      datacenter_id           = optional(number)
      use_default_load_object = optional(bool)
      load_object             = optional(string)
      load_object_port        = optional(number)
      load_servers            = optional(set(string))
    })))
  }))

  validation {
    condition     = alltrue([for r in var.resources : length(trimspace(r.name)) > 0])
    error_message = "name must not be empty or whitespace; it is the resource's API identifier."
  }

  default = {}
}
