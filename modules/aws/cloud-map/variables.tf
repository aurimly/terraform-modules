variable "namespaces" {
  description = "Map of Cloud Map namespaces keyed by an arbitrary identifier. Each entry creates one private DNS, public DNS or HTTP namespace."
  type = map(object({
    name        = string
    type        = string
    vpc_id      = optional(string)
    description = optional(string)
    tags        = optional(map(string), {})
  }))
  default = {}

  validation {
    condition     = alltrue([for n in var.namespaces : length(trimspace(n.name)) > 0])
    error_message = "namespace name must not be blank."
  }

  validation {
    condition     = alltrue([for n in var.namespaces : contains(["PRIVATE_DNS", "PUBLIC_DNS", "HTTP"], n.type)])
    error_message = "namespace type must be one of PRIVATE_DNS, PUBLIC_DNS or HTTP (case-sensitive)."
  }

  validation {
    condition     = alltrue([for n in var.namespaces : n.type != "PRIVATE_DNS" || (n.vpc_id != null && length(trimspace(n.vpc_id)) > 0)])
    error_message = "PRIVATE_DNS namespaces require a non-empty vpc_id."
  }

  validation {
    condition     = alltrue([for n in var.namespaces : n.type == "PRIVATE_DNS" || n.vpc_id == null])
    error_message = "vpc_id is only valid on PRIVATE_DNS namespaces (the API takes a VPC only there)."
  }
}

variable "services" {
  description = "Map of Cloud Map services keyed by an arbitrary identifier. Each entry creates one aws_service_discovery_service in an in-module namespace (namespace_key) or an existing one (namespace_id)."
  type = map(object({
    name          = string
    namespace_key = optional(string)
    namespace_id  = optional(string)
    description   = optional(string)
    dns_config = optional(object({
      routing_policy = optional(string, "MULTIVALUE")
      dns_records = map(object({
        ttl  = number
        type = string
      }))
    }))
    tags = optional(map(string), {})
  }))
  default = {}

  validation {
    condition     = alltrue([for s in var.services : length(trimspace(s.name)) > 0])
    error_message = "service name must not be blank."
  }

  validation {
    condition     = alltrue([for s in var.services : (s.namespace_key != null) != (s.namespace_id != null)])
    error_message = "each service needs exactly one of namespace_key (an in-module namespace) or namespace_id (an existing namespace ID)."
  }

  validation {
    condition     = alltrue([for s in var.services : s.namespace_key == null || contains(keys(var.namespaces), s.namespace_key)])
    error_message = "namespace_key must reference a key in var.namespaces."
  }

  validation {
    condition     = alltrue([for s in var.services : s.namespace_id == null || can(regex("^ns-[0-9a-z]+$", s.namespace_id)) || can(regex("^arn:aws[a-z-]*:servicediscovery:[a-z0-9-]+:[0-9]{12}:namespace/ns-[0-9a-z]+$", s.namespace_id))])
    error_message = "namespace_id must be a Cloud Map namespace ID (ns-...) or namespace ARN (...:namespace/ns-...). Use namespace_key for namespaces created by this module."
  }

  validation {
    condition = alltrue([for s in var.services : s.dns_config == null || (
      length(s.dns_config.dns_records) > 0 &&
      contains(["MULTIVALUE", "WEIGHTED"], s.dns_config.routing_policy) &&
      alltrue([for r in s.dns_config.dns_records : contains(["A", "AAAA", "SRV", "CNAME"], r.type)]) &&
      alltrue([for r in s.dns_config.dns_records : r.ttl >= 0 && r.ttl <= 2147483647 && floor(r.ttl) == r.ttl])
    )])
    error_message = "dns_config requires at least one record; routing_policy must be MULTIVALUE or WEIGHTED; record type must be A, AAAA, SRV or CNAME; ttl must be an integer between 0 and 2147483647."
  }

  validation {
    condition = alltrue([for s in var.services : s.dns_config == null || (
      length(distinct([for r in s.dns_config.dns_records : r.type])) == length(s.dns_config.dns_records) &&
      (
        length(distinct([for r in s.dns_config.dns_records : r.type])) == 1 ||
        (length(distinct([for r in s.dns_config.dns_records : r.type])) == 2 && alltrue([for t in distinct([for r in s.dns_config.dns_records : r.type]) : contains(["A", "AAAA"], t)]))
      )
    )])
    error_message = "dns_config: a service takes one record type, or the A/AAAA pair for dual-stack; no type may repeat and SRV/CNAME cannot be combined with another type."
  }

  validation {
    condition     = alltrue([for s in var.services : s.dns_config == null || s.dns_config.routing_policy == "WEIGHTED" || !contains([for r in s.dns_config.dns_records : r.type], "CNAME")])
    error_message = "dns_config: CNAME records require routing_policy = WEIGHTED (multivalue answer routing does not support CNAME)."
  }

  validation {
    condition     = alltrue([for s in var.services : s.namespace_key == null || s.dns_config != null || try(var.namespaces[s.namespace_key].type, null) == "HTTP"])
    error_message = "dns_config is required for services in a DNS namespace (PRIVATE_DNS or PUBLIC_DNS)."
  }

  validation {
    condition     = alltrue([for s in var.services : s.namespace_key == null || s.dns_config == null || try(var.namespaces[s.namespace_key].type, null) != "HTTP"])
    error_message = "dns_config is not valid on a service in an HTTP namespace (its instances are discoverable only through the DiscoverInstances API)."
  }
}
