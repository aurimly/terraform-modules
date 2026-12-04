variable "monitors" {
  description = "Map of NS1 monitoring jobs keyed by an arbitrary unique identifier (the key is not the job name). Valid `config` and `rules` keys/comparators depend on `job_type`; discover them via the NS1 API `GET /v1/monitoring/jobtypes`."
  type = map(object({
    name            = string
    job_type        = string
    regions         = set(string)
    frequency       = number
    config          = map(string)
    active          = optional(bool, true)
    rapid_recheck   = optional(bool, false)
    policy          = optional(string, "quorum")
    mute            = optional(bool, false)
    notes           = optional(string)
    notify_delay    = optional(number)
    notify_repeat   = optional(number)
    notify_failback = optional(bool, true)
    notify_regional = optional(bool)
    notify_list     = optional(string)
    rules = optional(list(object({
      key        = string
      comparison = string
      value      = string
    })), [])
  }))

  validation {
    condition     = alltrue([for m in var.monitors : contains(["all", "one", "quorum"], m.policy)])
    error_message = "each monitor policy must be one of: all, one, quorum."
  }
}
