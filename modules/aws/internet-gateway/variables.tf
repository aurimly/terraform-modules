variable "internet_gateways" {
  description = "Map of AWS Internet Gateways keyed by an arbitrary unique identifier. Each entry creates one aws_internet_gateway (attached to vpc_id when set, or detached when omitted)."
  type = map(object({
    name   = string
    vpc_id = optional(string)
    tags   = optional(map(string), {})
  }))
  default = {}

  validation {
    condition     = alltrue([for g in var.internet_gateways : length(trimspace(g.name)) > 0 && length(g.name) <= 255])
    error_message = "name must be non-empty and at most 255 characters (AWS tag-value limit applied to Name)."
  }

  validation {
    condition     = alltrue([for g in var.internet_gateways : g.vpc_id == null ? true : length(trimspace(g.vpc_id)) > 0])
    error_message = "vpc_id, when set, must be a non-empty VPC ID."
  }

  validation {
    condition     = length(distinct([for g in var.internet_gateways : g.vpc_id if g.vpc_id != null])) == length([for g in var.internet_gateways : g.vpc_id if g.vpc_id != null])
    error_message = "vpc_id must be unique across internet_gateways entries (AWS allows at most one Internet Gateway per VPC)."
  }
}

variable "egress_only_internet_gateways" {
  description = "Map of IPv6 Egress-Only Internet Gateways keyed by an arbitrary unique identifier. Each entry creates one aws_egress_only_internet_gateway attached to vpc_id (requires an IPv6 CIDR block on the VPC)."
  type = map(object({
    name   = string
    vpc_id = string
    tags   = optional(map(string), {})
  }))
  default = {}

  validation {
    condition     = alltrue([for g in var.egress_only_internet_gateways : length(trimspace(g.name)) > 0 && length(g.name) <= 255])
    error_message = "name must be non-empty and at most 255 characters (AWS tag-value limit applied to Name)."
  }

  validation {
    condition     = alltrue([for g in var.egress_only_internet_gateways : length(trimspace(g.vpc_id)) > 0])
    error_message = "vpc_id must be a non-empty VPC ID."
  }

  validation {
    condition     = length(distinct([for g in var.egress_only_internet_gateways : g.vpc_id])) == length(var.egress_only_internet_gateways)
    error_message = "vpc_id must be unique across egress_only_internet_gateways entries (AWS allows at most one Egress-Only Internet Gateway per VPC)."
  }
}
