variable "account_id" {
  description = "Cloudflare account ID that owns the posture rules."
  type        = string
}

variable "rules" {
  description = "Map of WARP device posture rules keyed by an arbitrary unique identifier. input is the provider's full union — set only the fields the rule type needs (the API validates per type, following the README table); issue_count stays a string upstream and is passed through as-is."
  type = map(object({
    name        = string
    type        = string
    description = optional(string)
    schedule    = optional(string)
    expiration  = optional(string)
    match = optional(list(object({
      platform = optional(string)
    })))
    input = optional(object({
      active_threats     = optional(number)
      auth_state         = optional(list(string))
      certificate_id     = optional(string)
      check_disks        = optional(list(string))
      check_private_key  = optional(bool)
      cn                 = optional(string)
      compliance_status  = optional(string)
      connection_id      = optional(string)
      count_operator     = optional(string)
      domain             = optional(string)
      eid_last_seen      = optional(string)
      enabled            = optional(bool)
      exists             = optional(bool)
      extended_key_usage = optional(list(string))
      id                 = optional(string)
      infected           = optional(bool)
      is_active          = optional(bool)
      issue_count        = optional(string)
      last_seen          = optional(string)
      locations = optional(object({
        paths        = optional(list(string))
        trust_stores = optional(list(string))
      }))
      network_status            = optional(string)
      operating_system          = optional(string)
      operational_state         = optional(string)
      operator                  = optional(string)
      os                        = optional(string)
      os_distro_name            = optional(string)
      os_distro_revision        = optional(string)
      os_version_extra          = optional(string)
      overall                   = optional(string)
      path                      = optional(string)
      require_all               = optional(bool)
      risk_level                = optional(string)
      score                     = optional(number)
      score_operator            = optional(string)
      sensor_config             = optional(string)
      sha256                    = optional(string)
      state                     = optional(string)
      subject_alternative_names = optional(list(string))
      thumbprint                = optional(string)
      total_score               = optional(number)
      update_window_days        = optional(number)
      version                   = optional(string)
      version_operator          = optional(string)
    }))
  }))
  validation {
    condition = alltrue([for r in var.rules : contains([
      "file", "application", "tanium", "gateway", "warp", "disk_encryption",
      "serial_number", "sentinelone", "carbonblack", "firewall", "os_version",
      "domain_joined", "client_certificate", "client_certificate_v2",
      "antivirus", "unique_client_id", "kolide", "tanium_s2s",
      "crowdstrike_s2s", "intune", "workspace_one", "sentinelone_s2s",
      "custom_s2s",
    ], r.type)])
    error_message = "type must be one of file, application, tanium, gateway, warp, disk_encryption, serial_number, sentinelone, carbonblack, firewall, os_version, domain_joined, client_certificate, client_certificate_v2, antivirus, unique_client_id, kolide, tanium_s2s, crowdstrike_s2s, intune, workspace_one, sentinelone_s2s or custom_s2s."
  }
  validation {
    condition     = alltrue([for r in var.rules : length(trimspace(r.name)) > 0])
    error_message = "name must not be empty or whitespace; it is the human-readable check identifier in the Zero Trust dashboard."
  }
  validation {
    condition = alltrue([for r in var.rules : r.match == null || alltrue([
      for m in r.match : m.platform == null || contains(["windows", "mac", "linux", "android", "ios", "chromeos"], m.platform)
    ])])
    error_message = "match.platform must be one of windows, mac, linux, android, ios or chromeos."
  }
}
