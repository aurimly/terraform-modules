variable "route_filters" {
  description = "Map of Equinix Fabric route filter policies keyed by an arbitrary unique identifier. Each entry creates one equinix_fabric_route_filter. Rules and connection attachments reference entries by key."
  type = map(object({
    name        = string
    type        = string # BGP_IPv4_PREFIX_FILTER, BGP_IPv6_PREFIX_FILTER
    description = optional(string)
    project = object({
      project_id = string
    })
  }))

  validation {
    condition     = alltrue([for f in var.route_filters : contains(["BGP_IPv4_PREFIX_FILTER", "BGP_IPv6_PREFIX_FILTER"], f.type)])
    error_message = "type must be BGP_IPv4_PREFIX_FILTER or BGP_IPv6_PREFIX_FILTER (case-sensitive)."
  }

  validation {
    condition     = alltrue([for f in var.route_filters : length(f.project.project_id) > 0])
    error_message = "project.project_id must be a non-empty Equinix IAM project id."
  }
}

variable "rules" {
  description = "Map of route filter rules keyed by an arbitrary unique identifier. Each entry creates one equinix_fabric_route_filter_rule on the referenced filter. name, prefix and prefix_match update in place — description is create-only (recreate under a new key to change it). Moving a rule to another filter is an honest destroy + create (the resource key includes the filter key)."
  type = map(object({
    filter_key   = string # key into var.route_filters
    name         = optional(string)
    prefix       = string           # CIDR, e.g. 192.168.0.0/24
    prefix_match = optional(string) # orlonger (upstream default), exact
    description  = optional(string)
  }))

  validation {
    condition     = alltrue([for r in var.rules : contains(keys(var.route_filters), r.filter_key)])
    error_message = "every rules[].filter_key must be a key of var.route_filters."
  }

  validation {
    condition     = alltrue([for r in var.rules : can(regex("^[0-9a-fA-F:.]+/\\d{1,3}$", r.prefix))])
    error_message = "prefix must be a CIDR (e.g. 192.168.0.0/24). The prefix family matching the filter type is enforced by the API at apply."
  }

  validation {
    condition     = alltrue([for r in var.rules : r.prefix_match == null || contains(["orlonger", "exact"], r.prefix_match)])
    error_message = "prefix_match must be orlonger or exact (case-sensitive); omit it for the upstream default (orlonger)."
  }

  validation {
    condition = alltrue([
      for fk in distinct([for r in var.rules : r.filter_key]) :
      length(distinct([
        for r in var.rules : r.name
        if r.filter_key == fk && r.name != null && r.name != ""
        ])) == length([
        for r in var.rules : r.name
        if r.filter_key == fk && r.name != null && r.name != ""
      ])
    ])
    error_message = "rule names must be unique per filter among named rules (two named rules with the same name on one filter is an API conflict)."
  }
}

variable "connection_attachments" {
  description = "Map of route filter connection attachments keyed by an arbitrary unique identifier. Each entry attaches the referenced filter to one existing connection (typically a fabric_connection output uuid) in the given direction."
  type = map(object({
    filter_key    = string # key into var.route_filters
    connection_id = string # Fabric connection uuid (consumer-side)
    direction     = string # INBOUND, OUTBOUND
  }))

  validation {
    condition     = alltrue([for a in var.connection_attachments : contains(keys(var.route_filters), a.filter_key)])
    error_message = "every connection_attachments[].filter_key must be a key of var.route_filters."
  }

  validation {
    condition     = alltrue([for a in var.connection_attachments : contains(["INBOUND", "OUTBOUND"], a.direction)])
    error_message = "direction must be INBOUND or OUTBOUND (case-sensitive)."
  }

  validation {
    condition     = length(distinct([for k, a in var.connection_attachments : "${a.filter_key}/${a.connection_id}/${a.direction}"])) == length(var.connection_attachments)
    error_message = "each (filter_key, connection_id, direction) triple must be unique — one attachment per filter, connection and direction."
  }
}
