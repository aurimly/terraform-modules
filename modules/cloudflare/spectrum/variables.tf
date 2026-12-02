variable "zone_id" {
  description = "Fallback Cloudflare zone ID used when an application omits its own zone_id. Must be set if any application omits zone_id."
  type        = string
  default     = ""
}

variable "applications" {
  description = "Map of Spectrum applications keyed by an arbitrary unique identifier. Every application needs at least one origin source: origin_direct, origin_dns, or origin_worker_id (validated)."
  type = map(object({
    protocol = string
    zone_id  = optional(string)
    dns = object({
      name = string
      type = string
    })
    origin_direct      = optional(list(string))
    origin_dns         = optional(object({ name = optional(string), ttl = optional(number), type = optional(string) }))
    origin_port        = optional(any)
    origin_worker_id   = optional(string)
    virtual_network_id = optional(string)
    traffic_type       = optional(string)
    tls                = optional(string)
    proxy_protocol     = optional(string)
    argo_smart_routing = optional(bool)
    ip_firewall        = optional(bool)
    edge_ips = optional(object({
      type         = string
      connectivity = optional(string)
      ips          = optional(list(string))
    }))
  }))

  validation {
    condition     = alltrue([for app in var.applications : length(trimspace(app.dns.name)) > 0])
    error_message = "dns.name must not be empty or whitespace; it is the DNS name the application is served on."
  }

  validation {
    condition = alltrue([for app in var.applications :
      app.edge_ips == null || app.edge_ips.type != "static" || try(length(app.edge_ips.ips), 0) > 0
    ])
    error_message = "edge_ips.type = \"static\" requires at least one customer-owned IP in edge_ips.ips."
  }
}
