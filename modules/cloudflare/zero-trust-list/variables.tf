variable "account_id" {
  description = "Cloudflare account ID that owns the lists."
  type        = string
}

variable "lists" {
  description = "Map of Zero Trust lists keyed by an arbitrary unique identifier. Items are the list's values; an empty or unset items block creates the list shell for later population."
  type = map(object({
    name        = string
    type        = string
    description = optional(string)
    items = optional(set(object({
      value       = string
      description = optional(string)
    })))
  }))
  validation {
    condition     = alltrue([for l in var.lists : contains(["SERIAL", "URL", "DOMAIN", "EMAIL", "IP", "CATEGORY", "LOCATION", "DEVICE", "AAGUID"], l.type)])
    error_message = "type must be one of SERIAL, URL, DOMAIN, EMAIL, IP, CATEGORY, LOCATION, DEVICE or AAGUID."
  }
  validation {
    condition     = alltrue([for l in var.lists : length(trimspace(l.name)) > 0])
    error_message = "name must not be empty or whitespace; it is the list identifier shown in the Zero Trust dashboard."
  }
  validation {
    condition     = alltrue([for l in var.lists : l.items == null || alltrue([for i in l.items : length(trimspace(i.value)) > 0])])
    error_message = "items entries must have a non-empty value."
  }
}
