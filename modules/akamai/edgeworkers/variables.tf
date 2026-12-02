variable "edgeworkers" {
  description = "Map of EdgeWorkers keyed by an arbitrary unique identifier, each with an optional activation. The code bundle is a consumer-built .tgz passed via local_bundle (the provider falls back to EW_DEFAULT_BUNDLE_URL and then the hello-world bundle when unset); changing the bundle uploads a new version and a configured activation follows the latest version automatically. Pair with akamai/property to attach the EdgeWorker to a delivery config through the edgeWorkers behavior."
  type = map(object({
    name             = string
    group_id         = string
    resource_tier_id = number
    local_bundle     = optional(string)
    activation = optional(object({
      network  = string
      note     = optional(string)
      auto_pin = optional(bool)
    }))
  }))

  validation {
    condition     = alltrue([for w in var.edgeworkers : length(trimspace(w.name)) > 0])
    error_message = "name must not be empty or whitespace; it is the edgeworker's identifier."
  }

  validation {
    condition = alltrue([for w in var.edgeworkers :
      w.activation == null || contains(["STAGING", "PRODUCTION"], w.activation.network)
    ])
    error_message = "activation.network must be STAGING or PRODUCTION (uppercase — EdgeWorkers activations use the API's casing)."
  }
}

variable "edgekv_namespaces" {
  description = "Map of EdgeKV namespaces keyed by an arbitrary unique identifier. namespace_name is 1-32 characters; retention_in_seconds is 0 (default 24h on the API side) or 86400-315360000; geo_location is US (valid on both networks, the default), or EU/JP/GLOBAL on production only. group_id is numeric (unlike the edgeworkers group_id, which takes grp_ strings). Namespaces carry prevent_destroy — lift the guard to delete one, after emptying its groups."
  type = map(object({
    namespace_name       = string
    network              = string
    retention_in_seconds = number
    group_id             = number
    geo_location         = optional(string)
  }))

  validation {
    condition     = alltrue([for n in var.edgekv_namespaces : length(n.namespace_name) >= 1 && length(n.namespace_name) <= 32])
    error_message = "namespace_name must be 1 to 32 characters."
  }

  validation {
    condition     = alltrue([for n in var.edgekv_namespaces : contains(["staging", "production"], n.network)])
    error_message = "network must be staging or production (lowercase — EdgeKV uses the API's casing)."
  }

  validation {
    condition = alltrue([for n in var.edgekv_namespaces :
      n.retention_in_seconds == 0 || (n.retention_in_seconds >= 86400 && n.retention_in_seconds <= 315360000)
    ])
    error_message = "retention_in_seconds must be 0 (API default applies) or between 86400 (24 hours) and 315360000 (10 years)."
  }

  validation {
    condition = alltrue([for n in var.edgekv_namespaces :
      n.geo_location == null ||
      n.geo_location == "US" ||
      (contains(["EU", "JP", "GLOBAL"], n.geo_location) && n.network == "production")
    ])
    error_message = "geo_location must be US (valid on both networks, the default) or EU, JP, GLOBAL on production only."
  }
}

variable "edgekv_groups" {
  description = "Map of EdgeKV group item sets keyed by an arbitrary unique identifier. Each set writes items (a map of key => value) into one group of the namespace referenced by namespace_key; the namespace reference wires group items to resolve after (and destroy before) the namespace. Items larger than 2 KB are rejected by the API."
  type = map(object({
    namespace_key = string
    network       = string
    group_name    = string
    items         = map(string)
  }))

  validation {
    condition     = alltrue([for g in var.edgekv_groups : contains(["staging", "production"], g.network)])
    error_message = "network must be staging or production (lowercase — EdgeKV uses the API's casing)."
  }

  validation {
    condition     = alltrue([for g in var.edgekv_groups : length(trimspace(g.group_name)) > 0])
    error_message = "group_name must not be empty or whitespace."
  }
}
