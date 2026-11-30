variable "account_id" {
  description = "Cloudflare account ID that owns the Gateway policies."
  type        = string
}

variable "policies" {
  description = "Map of Gateway (WARP) policies keyed by an arbitrary unique identifier. rule_settings is the provider's full union — set only the fields the rule's filter/action allows (the API validates per type, following the README table); unsupported fields on a rule type cause drift or API errors."
  type = map(object({
    name           = string
    action         = string
    description    = optional(string)
    precedence     = optional(number)
    enabled        = optional(bool, true)
    filters        = optional(list(string))
    traffic        = optional(string)
    identity       = optional(string)
    device_posture = optional(string)
    expiration = optional(object({
      expires_at = string
      duration   = optional(number)
    }))
    schedule = optional(object({
      mon       = optional(string)
      tue       = optional(string)
      wed       = optional(string)
      thu       = optional(string)
      fri       = optional(string)
      sat       = optional(string)
      sun       = optional(string)
      time_zone = optional(string)
    }))
    rule_settings = optional(object({
      add_headers        = optional(map(list(string)))
      allow_child_bypass = optional(bool)
      biso_admin_controls = optional(object({
        copy     = optional(string)
        dcp      = optional(bool)
        dd       = optional(bool)
        dk       = optional(bool)
        download = optional(string)
        dp       = optional(bool)
        du       = optional(bool)
        keyboard = optional(string)
        paste    = optional(string)
        printing = optional(string)
        upload   = optional(string)
        version  = optional(string)
        wm_id    = optional(string)
      }))
      block_page = optional(object({
        target_uri      = string
        include_context = optional(bool)
      }))
      block_page_enabled = optional(bool)
      block_reason       = optional(string)
      bypass_parent_rule = optional(bool)
      check_session = optional(object({
        duration = optional(string)
        enforce  = optional(bool)
      }))
      delete_headers = optional(list(string))
      dns_resolvers = optional(object({
        ipv4 = optional(list(object({
          ip                            = string
          port                          = optional(number)
          route_through_private_network = optional(bool)
          vnet_id                       = optional(string)
        })))
        ipv6 = optional(list(object({
          ip                            = string
          port                          = optional(number)
          route_through_private_network = optional(bool)
          vnet_id                       = optional(string)
        })))
      }))
      egress = optional(object({
        ipv4          = optional(string)
        ipv4_fallback = optional(string)
        ipv6          = optional(string)
      }))
      forensic_copy = optional(object({
        enabled = optional(bool)
      }))
      forward = optional(object({
        worker_id = string
      }))
      ignore_cname_category_matches      = optional(bool)
      insecure_disable_dnssec_validation = optional(bool)
      ip_categories                      = optional(bool)
      ip_indicator_feeds                 = optional(bool)
      l4override = optional(object({
        ip   = optional(string)
        port = optional(number)
      }))
      notification_settings = optional(object({
        enabled         = optional(bool)
        include_context = optional(bool)
        msg             = optional(string)
        support_url     = optional(string)
      }))
      override_host = optional(string)
      override_ips  = optional(list(string))
      payload_log = optional(object({
        enabled = optional(bool)
      }))
      quarantine = optional(object({
        file_types = optional(list(string))
      }))
      redirect = optional(object({
        target_uri              = string
        include_context         = optional(bool)
        preserve_path_and_query = optional(bool)
      }))
      resolve_dns_internally = optional(object({
        fallback = optional(string)
        view_id  = optional(string)
      }))
      resolve_dns_through_cloudflare = optional(bool)
      set_headers                    = optional(map(list(string)))
      untrusted_cert = optional(object({
        action = optional(string)
      }))
    }))
  }))
  validation {
    condition = alltrue([for p in var.policies : contains([
      "on", "off", "allow", "block", "scan", "noscan", "safesearch",
      "ytrestricted", "isolate", "noisolate", "override", "l4_override",
      "egress", "resolve", "quarantine", "redirect", "forward",
    ], p.action)])
    error_message = "action must be one of on, off, allow, block, scan, noscan, safesearch, ytrestricted, isolate, noisolate, override, l4_override, egress, resolve, quarantine, redirect or forward."
  }
  validation {
    condition     = alltrue([for p in var.policies : length(trimspace(p.name)) > 0])
    error_message = "name must not be empty or whitespace; it is the human-readable rule identifier in the Zero Trust dashboard."
  }
  validation {
    condition     = alltrue([for p in var.policies : p.filters == null || length(p.filters) <= 1])
    error_message = "filters takes at most one value — the rule's protocol/layer (dns, http, l4, dns_resolver or egress)."
  }
  validation {
    condition     = alltrue([for p in var.policies : p.traffic == null || length(trimspace(p.traffic)) > 0])
    error_message = "traffic must be a non-empty wirefilter expression when set."
  }
}
