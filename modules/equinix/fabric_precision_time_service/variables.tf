variable "precision_time_services" {
  description = "Map of Equinix Fabric Precision Time services keyed by an arbitrary unique identifier. Each entry creates one equinix_fabric_precision_time_service."
  type = map(object({
    name = string
    type = string # NTP, PTP
    package = object({
      code = string # NTP_STANDARD, NTP_ENTERPRISE, PTP_STANDARD, PTP_ENTERPRISE
    })
    connections = list(object({
      uuid = string
    }))
    ipv4 = object({
      primary         = string
      secondary       = string
      network_mask    = string
      default_gateway = string
    })
    ntp_advanced_configuration = optional(list(object({
      type       = string # ASCII, HEX
      key_number = number # 1..65535
    })), [])
    ptp_advanced_configuration = optional(object({
      time_scale             = string # ARB, PTP
      domain                 = number # 0..127
      priority1              = number # 0..248
      priority2              = number # 0..248
      log_announce_interval  = number # -3..1
      log_sync_interval      = number # -5..1
      log_delay_req_interval = number # -5..1
      transport_mode         = string # MULTICAST, UNICAST, HYBRID
      grant_time             = number # 30..7200
    }))
    timeouts = optional(object({
      create = optional(string)
    }))
  }))

  validation {
    condition     = alltrue([for s in var.precision_time_services : can(regex("^[a-zA-Z0-9_-]{1,24}$", s.name))])
    error_message = "name must be 1 to 24 characters, letters, digits, hyphens or underscores only."
  }

  validation {
    condition     = alltrue([for s in var.precision_time_services : contains(["NTP", "PTP"], s.type)])
    error_message = "type must be NTP or PTP (case-sensitive)."
  }

  validation {
    condition     = alltrue([for s in var.precision_time_services : contains(["NTP_STANDARD", "NTP_ENTERPRISE", "PTP_STANDARD", "PTP_ENTERPRISE"], s.package.code)])
    error_message = "package.code must be one of NTP_STANDARD, NTP_ENTERPRISE, PTP_STANDARD or PTP_ENTERPRISE (case-sensitive)."
  }

  validation {
    condition = alltrue([
      for s in var.precision_time_services :
      length(s.connections) >= 1 &&
      alltrue([for c in s.connections : length(c.uuid) > 0]) &&
      alltrue([
        for v in [s.ipv4.primary, s.ipv4.secondary, s.ipv4.network_mask, s.ipv4.default_gateway] :
        can(regex("^(\\d{1,3}\\.){3}\\d{1,3}$", v)) && can(cidrhost("${v}/32", 0))
      ])
    ])
    error_message = "connections must contain at least one non-empty uuid and ipv4.primary, secondary, network_mask and default_gateway must be dotted-quad IPv4 addresses."
  }

  validation {
    condition = alltrue([
      for s in var.precision_time_services :
      alltrue([for n in s.ntp_advanced_configuration : contains(["ASCII", "HEX"], n.type)]) &&
      alltrue([for n in s.ntp_advanced_configuration : n.key_number == floor(n.key_number) && n.key_number >= 1 && n.key_number <= 65535]) &&
      length(distinct([for n in s.ntp_advanced_configuration : n.key_number])) == length(s.ntp_advanced_configuration)
    ])
    error_message = "ntp_advanced_configuration[].type must be ASCII or HEX (case-sensitive), key_number a whole number 1..65535, and key_number values must be distinct within a service."
  }

  validation {
    condition = alltrue([
      for s in var.precision_time_services :
      s.ptp_advanced_configuration == null ? true : (
        contains(["ARB", "PTP"], s.ptp_advanced_configuration.time_scale) &&
        contains(["MULTICAST", "UNICAST", "HYBRID"], s.ptp_advanced_configuration.transport_mode) &&
        s.ptp_advanced_configuration.domain == floor(s.ptp_advanced_configuration.domain) && s.ptp_advanced_configuration.domain >= 0 && s.ptp_advanced_configuration.domain <= 127 &&
        s.ptp_advanced_configuration.priority1 == floor(s.ptp_advanced_configuration.priority1) && s.ptp_advanced_configuration.priority1 >= 0 && s.ptp_advanced_configuration.priority1 <= 248 &&
        s.ptp_advanced_configuration.priority2 == floor(s.ptp_advanced_configuration.priority2) && s.ptp_advanced_configuration.priority2 >= 0 && s.ptp_advanced_configuration.priority2 <= 248 &&
        s.ptp_advanced_configuration.log_announce_interval == floor(s.ptp_advanced_configuration.log_announce_interval) && s.ptp_advanced_configuration.log_announce_interval >= -3 && s.ptp_advanced_configuration.log_announce_interval <= 1 &&
        s.ptp_advanced_configuration.log_sync_interval == floor(s.ptp_advanced_configuration.log_sync_interval) && s.ptp_advanced_configuration.log_sync_interval >= -5 && s.ptp_advanced_configuration.log_sync_interval <= 1 &&
        s.ptp_advanced_configuration.log_delay_req_interval == floor(s.ptp_advanced_configuration.log_delay_req_interval) && s.ptp_advanced_configuration.log_delay_req_interval >= -5 && s.ptp_advanced_configuration.log_delay_req_interval <= 1 &&
        s.ptp_advanced_configuration.grant_time == floor(s.ptp_advanced_configuration.grant_time) && s.ptp_advanced_configuration.grant_time >= 30 && s.ptp_advanced_configuration.grant_time <= 7200
      )
    ])
    error_message = "ptp_advanced_configuration requires time_scale ARB or PTP, transport_mode MULTICAST, UNICAST or HYBRID, and whole-number values in the provider ranges (domain 0..127, priority1/2 0..248, log_announce_interval -3..1, log_sync_interval and log_delay_req_interval -5..1, grant_time 30..7200)."
  }
}

variable "ntp_keys" {
  description = "Map of service key => { \"<key_number>\" => authentication key } (sensitive). Every ntp_advanced_configuration key_number must have an entry here."
  type        = map(map(string))
  sensitive   = true
  default     = {}

  validation {
    condition     = nonsensitive(alltrue([for k in keys(var.ntp_keys) : contains(keys(var.precision_time_services), k)]))
    error_message = "every ntp_keys key must be a key of var.precision_time_services."
  }
}
