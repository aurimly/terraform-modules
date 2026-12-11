variable "connections" {
  description = "Map of requester-side AWS VPC peering connections keyed by an arbitrary unique identifier. Each entry creates one aws_vpc_peering_connection."
  type = map(object({
    name          = string
    vpc_id        = string
    peer_vpc_id   = string
    peer_owner_id = optional(string)
    peer_region   = optional(string)
    auto_accept   = optional(bool, false)
    requester = optional(object({
      allow_remote_vpc_dns_resolution = optional(bool)
    }))
    accepter = optional(object({
      allow_remote_vpc_dns_resolution = optional(bool)
    }))
    tags = optional(map(string), {})
  }))
  default = {}

  validation {
    condition     = alltrue([for c in var.connections : length(trimspace(c.name)) > 0 && length(c.name) <= 255])
    error_message = "name must be non-empty and at most 255 characters (AWS tag-value limit applied to Name)."
  }

  validation {
    condition     = alltrue([for c in var.connections : length(trimspace(c.vpc_id)) > 0 && length(trimspace(c.peer_vpc_id)) > 0])
    error_message = "vpc_id and peer_vpc_id must be non-empty VPC IDs."
  }

  validation {
    condition     = alltrue([for c in var.connections : c.vpc_id != c.peer_vpc_id])
    error_message = "vpc_id and peer_vpc_id must differ (a VPC cannot peer with itself)."
  }

  validation {
    condition     = alltrue([for c in var.connections : c.peer_owner_id == null ? true : can(regex("^[0-9]{12}$", c.peer_owner_id))])
    error_message = "peer_owner_id, when set, must be a 12-digit AWS account ID."
  }

  validation {
    condition     = alltrue([for c in var.connections : c.peer_region == null ? true : length(trimspace(c.peer_region)) > 0])
    error_message = "peer_region, when set, must be a non-empty AWS region name."
  }

  validation {
    condition     = alltrue([for c in var.connections : !c.auto_accept || c.peer_region == null])
    error_message = "auto_accept cannot be true when peer_region is set (cross-region peering must be accepted on the accepter side)."
  }

  validation {
    condition     = alltrue([for c in var.connections : (c.requester == null && c.accepter == null) || c.auto_accept])
    error_message = "inline requester/accepter DNS options on connections require auto_accept = true; for cross-account or cross-region peering, use accepters and standalone options once the peering is active."
  }

  validation {
    condition = alltrue([
      for c in var.connections :
      (c.requester == null ? true : c.requester.allow_remote_vpc_dns_resolution != null) &&
      (c.accepter == null ? true : c.accepter.allow_remote_vpc_dns_resolution != null)
    ])
    error_message = "requester and accepter blocks, when set, must specify allow_remote_vpc_dns_resolution."
  }
}

variable "accepters" {
  description = "Map of accepter-side AWS VPC peering connection accepters keyed by an arbitrary unique identifier. Each entry creates one aws_vpc_peering_connection_accepter in the accepter account/region."
  type = map(object({
    vpc_peering_connection_id = string
    auto_accept               = optional(bool, true)
    name                      = optional(string)
    accepter = optional(object({
      allow_remote_vpc_dns_resolution = optional(bool)
    }))
    requester = optional(object({
      allow_remote_vpc_dns_resolution = optional(bool)
    }))
    tags = optional(map(string), {})
  }))
  default = {}

  validation {
    condition     = alltrue([for a in var.accepters : length(trimspace(a.vpc_peering_connection_id)) > 0])
    error_message = "vpc_peering_connection_id must be a non-empty VPC peering connection ID."
  }

  validation {
    condition     = length(distinct([for a in var.accepters : a.vpc_peering_connection_id])) == length(var.accepters)
    error_message = "vpc_peering_connection_id must be unique across accepters."
  }

  validation {
    condition     = alltrue([for a in var.accepters : a.name == null ? true : (length(trimspace(a.name)) > 0 && length(a.name) <= 255)])
    error_message = "name, when set, must be non-empty and at most 255 characters (AWS tag-value limit applied to Name)."
  }

  validation {
    condition = alltrue([
      for a in var.accepters :
      (a.accepter == null ? true : a.accepter.allow_remote_vpc_dns_resolution != null) &&
      (a.requester == null ? true : a.requester.allow_remote_vpc_dns_resolution != null)
    ])
    error_message = "accepter and requester blocks, when set, must specify allow_remote_vpc_dns_resolution."
  }
}

variable "options" {
  description = "Map of standalone AWS VPC peering connection DNS options keyed by an arbitrary unique identifier. For cross-account or cross-region peerings (auto_accept = false), apply options after the peering is active (in a downstream unit via vpc_peering_connection_id, or on a second pass after acceptance)."
  type = map(object({
    connection_key            = optional(string)
    accepter_key              = optional(string)
    vpc_peering_connection_id = optional(string)
    requester = optional(object({
      allow_remote_vpc_dns_resolution = optional(bool)
    }))
    accepter = optional(object({
      allow_remote_vpc_dns_resolution = optional(bool)
    }))
  }))
  default = {}

  validation {
    condition = alltrue([
      for o in var.options : length([
        for ref in [o.connection_key, o.accepter_key, o.vpc_peering_connection_id] : ref if ref != null
      ]) == 1
    ])
    error_message = "each options entry must set exactly one of connection_key, accepter_key, or vpc_peering_connection_id."
  }

  validation {
    condition = alltrue([
      for o in var.options :
      (o.connection_key == null ? true : length(trimspace(o.connection_key)) > 0) &&
      (o.accepter_key == null ? true : length(trimspace(o.accepter_key)) > 0) &&
      (o.vpc_peering_connection_id == null ? true : length(trimspace(o.vpc_peering_connection_id)) > 0)
    ])
    error_message = "connection_key, accepter_key, and vpc_peering_connection_id, when set, must be non-empty."
  }

  validation {
    condition     = alltrue([for o in var.options : o.requester != null || o.accepter != null])
    error_message = "each options entry must set at least one of requester or accepter."
  }

  validation {
    condition = alltrue([
      for o in var.options :
      (o.requester == null ? true : o.requester.allow_remote_vpc_dns_resolution != null) &&
      (o.accepter == null ? true : o.accepter.allow_remote_vpc_dns_resolution != null)
    ])
    error_message = "requester and accepter blocks, when set, must specify allow_remote_vpc_dns_resolution."
  }

  validation {
    condition = length(distinct([
      for o in var.options : o.connection_key != null ? "conn:${o.connection_key}" : o.accepter_key != null ? "acc:${o.accepter_key}" : "id:${o.vpc_peering_connection_id}"
      if o.connection_key != null || o.accepter_key != null || o.vpc_peering_connection_id != null
      ])) == length([
      for o in var.options : true
      if o.connection_key != null || o.accepter_key != null || o.vpc_peering_connection_id != null
    ])
    error_message = "each peering connection can have at most one options entry."
  }
}
