variable "account_id" {
  description = "Fallback Cloudflare account ID used when a site omits its own account_id. Must be set if any site omits account_id."
  type        = string
  default     = ""
}

variable "sites" {
  description = "Map of Web Analytics sites keyed by an arbitrary unique identifier. Each entry creates one cloudflare_web_analytics_site; the key disambiguates sites that share a host or zone."
  type = map(object({
    account_id   = optional(string)
    zone_tag     = optional(string)
    host         = optional(string)
    auto_install = bool
    enabled      = optional(bool)
    lite         = optional(bool)
  }))
  default = {}

  validation {
    condition     = alltrue([for s in var.sites : s.auto_install != null])
    error_message = "auto_install must be set explicitly to true or false; the API returns it on refresh, so omitting it causes recurring diffs."
  }

  validation {
    condition     = alltrue([for s in var.sites : s.account_id == null || length(trimspace(s.account_id)) > 0])
    error_message = "account_id, when set, must not be empty or whitespace; omit it to use the module-level fallback."
  }

  validation {
    condition     = alltrue([for s in var.sites : s.enabled == null || s.auto_install == true])
    error_message = "enabled can be set only when auto_install is true."
  }

  validation {
    condition = alltrue([
      for s in var.sites :
      (s.zone_tag != null && length(trimspace(s.zone_tag)) > 0 && s.host == null) ||
      (s.host != null && length(trimspace(s.host)) > 0 && s.zone_tag == null)
    ])
    error_message = "Exactly one of zone_tag (proxied site) or host (gray-clouded site) must be set and non-empty; omit the other."
  }
}
