variable "bastions" {
  description = "Map of Azure Bastion hosts keyed by an arbitrary identifier. Feature flags are SKU-gated: Standard/Premium allow file_copy, ip_connect, kerberos, shareable_link and tunneling; session_recording is Premium-only. Basic always runs 2 scale units; Developer is a special no-pip, single-instance SKU attached to one virtual network."
  type = map(object({
    name                      = string
    resource_group_name       = string
    location                  = string
    sku                       = optional(string, "Basic")
    copy_paste_enabled        = optional(bool, true)
    file_copy_enabled         = optional(bool)
    ip_connect_enabled        = optional(bool)
    kerberos_enabled          = optional(bool)
    scale_units               = optional(number)
    session_recording_enabled = optional(bool)
    shareable_link_enabled    = optional(bool)
    tunneling_enabled         = optional(bool)
    virtual_network_id        = optional(string)
    tags                      = optional(map(string), {})
    zones                     = optional(list(string))
    ip_configuration = optional(object({
      name                 = string
      subnet_id            = string
      public_ip_address_id = optional(string)
    }))
  }))
  validation {
    condition     = alltrue([for b in var.bastions : contains(["Developer", "Basic", "Standard", "Premium"], b.sku)])
    error_message = "sku must be one of Developer, Basic, Standard or Premium. Downgrading the SKU forces replacement."
  }
  validation {
    condition = alltrue([
      for b in var.bastions : b.sku != "Developer" || (b.virtual_network_id != null && can(regex("^/", b.virtual_network_id)))
    ])
    error_message = "Developer bastions require virtual_network_id as a full ARM resource ID — the Developer SKU has no ip_configuration public IP and attaches directly to one virtual network."
  }
  validation {
    condition = alltrue([
      for b in var.bastions : b.sku == "Developer" || (b.ip_configuration != null && can(regex("^/", b.ip_configuration.subnet_id)))
    ])
    error_message = "Basic, Standard and Premium bastions require an ip_configuration with subnet_id as a full ARM resource ID (starts with \"/\"). The subnet must be named AzureBastionSubnet with at least a /26 mask."
  }
  validation {
    condition     = alltrue([for b in var.bastions : b.sku != "Developer" || b.ip_configuration == null])
    error_message = "Developer bastions must leave ip_configuration unset — they attach to virtual_network_id directly and have no public IP configuration."
  }
  validation {
    condition = alltrue([
      for b in var.bastions : b.ip_configuration == null || b.ip_configuration.public_ip_address_id == null || can(regex("^/", b.ip_configuration.public_ip_address_id))
    ])
    error_message = "ip_configuration.public_ip_address_id, when set, must be a full ARM resource ID; it is required for the Basic and Standard SKUs. Omit it with the Premium SKU for a Private-Only deployment."
  }
  validation {
    condition = alltrue([
      for b in var.bastions : b.ip_configuration == null || (b.sku != "Basic" && b.sku != "Standard") || b.ip_configuration.public_ip_address_id != null
    ])
    error_message = "public_ip_address_id is required for the Basic and Standard SKUs."
  }
  validation {
    condition = alltrue([
      for b in var.bastions : alltrue([
        for flag in [
          { on = b.file_copy_enabled },
          { on = b.ip_connect_enabled },
          { on = b.kerberos_enabled },
          { on = b.shareable_link_enabled },
          { on = b.tunneling_enabled },
        ] : flag.on != true || contains(["Standard", "Premium"], b.sku)
      ])
    ])
    error_message = "file_copy_enabled, ip_connect_enabled, kerberos_enabled, shareable_link_enabled and tunneling_enabled are only supported on the Standard and Premium SKUs."
  }
  validation {
    condition     = alltrue([for b in var.bastions : b.session_recording_enabled != true || b.sku == "Premium"])
    error_message = "session_recording_enabled is only supported on the Premium SKU."
  }
  validation {
    condition     = alltrue([for b in var.bastions : b.scale_units == null || (b.scale_units >= 2 && b.scale_units <= 50)])
    error_message = "scale_units must be between 2 and 50. It is always 2 for the Basic SKU and can only be changed on Standard and Premium."
  }
  validation {
    condition = alltrue(flatten([
      for key, b in var.bastions : [
        length(trimspace(b.name)) > 0 && length(trimspace(b.resource_group_name)) > 0 && length(trimspace(b.location)) > 0,
        b.ip_configuration == null || length(b.ip_configuration.name) > 0,
        [
          for other_key, w in var.bastions :
          key == other_key || lower(b.name) != lower(w.name) || lower(b.resource_group_name) != lower(w.resource_group_name)
        ]
      ]
    ]))
    error_message = "name, resource_group_name and location must not be empty, ip_configuration.name must not be empty, and bastion names must be unique within their resource group, case-insensitively."
  }
  validation {
    condition     = alltrue([for b in var.bastions : b.virtual_network_id == null || can(regex("^/", b.virtual_network_id))])
    error_message = "virtual_network_id, when set, must be a full ARM resource ID (starts with \"/\")."
  }
  validation {
    condition     = alltrue([for b in var.bastions : length(b.tags) <= 50 && alltrue([for k, v in b.tags : length(k) <= 512 && length(v) <= 256])])
    error_message = "tags are limited to 50 entries per resource, keys to 512 characters and values to 256 characters (provider-enforced limits)."
  }
}
