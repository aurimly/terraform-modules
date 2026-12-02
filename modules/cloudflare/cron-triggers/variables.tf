variable "account_id" {
  description = "Fallback Cloudflare account ID used when a cron trigger omits its own account_id. Must be set if any entry omits account_id."
  type        = string
  default     = ""
}

variable "cron_triggers" {
  description = "Map of Worker cron schedules keyed by an arbitrary unique identifier. Each entry owns the complete schedule set of one script (script_name) — create and update PUT the full list, so an empty schedules list clears the script's schedules. The module never creates the script itself."
  type = map(object({
    script_name = string
    account_id  = optional(string)
    schedules   = list(string)
  }))

  validation {
    condition     = alltrue([for entry in var.cron_triggers : length(trimspace(entry.script_name)) > 0])
    error_message = "script_name must not be empty or whitespace; it is the Worker script the schedules attach to."
  }

  validation {
    condition = alltrue(flatten([
      for key, entry in var.cron_triggers :
      [
        for other_key, other in var.cron_triggers :
        key == other_key || other.script_name != entry.script_name ||
        coalesce(entry.account_id, var.account_id) != coalesce(other.account_id, var.account_id)
      ]
    ]))
    error_message = "(resolved account_id, script_name) must be unique within the module — the resource PUTs the full schedule set of its script, so two entries for the same script overwrite each other (script names are case-sensitive API keys)."
  }

  validation {
    condition     = alltrue([for entry in var.cron_triggers : alltrue([for cron in entry.schedules : length(trimspace(cron)) > 0])])
    error_message = "cron expressions must not be empty or whitespace — set a complete cron schedule string (e.g. \"*/5 * * * *\"), or an empty schedules list to clear the script's schedules."
  }

  default = {}
}
