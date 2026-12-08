variable "ip_blocks" {
  description = "Map of Equinix Fabric IP blocks keyed by an arbitrary unique identifier. The resource is fully immutable: every change (including a renamed map key) destroys and recreates the block, releasing its prefix."
  type = map(object({
    type = string # IPV4_IP_BLOCK, IPV6_IP_BLOCK
    project = object({
      project_id = string
    })
    location = optional(object({
      metro_code = string # e.g. SV, DC, AM
    }))
    prefix        = optional(string) # CIDR prefix (e.g. 192.0.2.0/28)
    prefix_length = optional(number) # CIDR prefix length (e.g. 28 for a /28 block)
    account = optional(object({
      account_number = string
    }))
  }))

  validation {
    condition     = alltrue([for b in var.ip_blocks : contains(["IPV4_IP_BLOCK", "IPV6_IP_BLOCK"], b.type)])
    error_message = "type must be IPV4_IP_BLOCK or IPV6_IP_BLOCK (case-sensitive)."
  }

  validation {
    condition     = alltrue([for b in var.ip_blocks : length(b.project.project_id) > 0])
    error_message = "project.project_id must be a non-empty Equinix IAM project id."
  }
}
