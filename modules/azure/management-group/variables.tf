variable "management_groups" {
  description = "Map of management groups keyed by an arbitrary unique identifier. Each entry creates one azurerm_management_group. Entries without a parent are created at the tenant root (unless parent_management_group_id names an existing group); entries with parent_management_group_key are nested under the referenced entry of the same map, up to Azure's six-level limit."
  type = map(object({
    name                        = optional(string)
    display_name                = optional(string)
    parent_management_group_key = optional(string)
    parent_management_group_id  = optional(string)
  }))
  default = {}

  validation {
    condition = alltrue([
      for g in values(var.management_groups) :
      g.name == null || can(regex("^[a-zA-Z0-9_().-]{1,90}$", g.name))
    ])
    error_message = "name must be 1 to 90 characters and may only contain ASCII letters, digits, \"-\", \"_\", \"(\", \")\" and \".\", or be null to let Azure generate a UUID."
  }

  validation {
    condition = alltrue([
      for k, g in var.management_groups :
      g.parent_management_group_key == null || (contains(keys(var.management_groups), g.parent_management_group_key) && g.parent_management_group_key != k)
    ])
    error_message = "parent_management_group_key must reference another key of management_groups; a group cannot be its own parent."
  }

  validation {
    condition = alltrue([
      for g in values(var.management_groups) :
      !(g.parent_management_group_key != null && g.parent_management_group_id != null)
    ])
    error_message = "each management group must set at most one of parent_management_group_key (a group of this call) and parent_management_group_id (a group managed elsewhere)."
  }

  validation {
    condition = alltrue([
      for g in values(var.management_groups) :
      g.parent_management_group_id == null || can(regex("^/providers/Microsoft\\.Management/managementGroups/[^/]+$", g.parent_management_group_id))
    ])
    error_message = "parent_management_group_id must be a management group ID of the form \"/providers/Microsoft.Management/managementGroups/<name>\" (exact casing). Use parent_management_group_key for a group created by this call."
  }

  validation {
    condition     = length(distinct([for g in values(var.management_groups) : lower(g.name) if g.name != null])) == length([for g in values(var.management_groups) : lower(g.name) if g.name != null])
    error_message = "name must be unique across entries (case-insensitive); Azure requires management group names to be unique within the tenant."
  }

  validation {
    condition = alltrue([
      for g in values(var.management_groups) :
      g.display_name == null || length(trimspace(g.display_name)) > 0
    ])
    error_message = "display_name must not be empty or whitespace when set; leave it null to use the group name."
  }
}

variable "subscription_associations" {
  description = "Map of management group subscription associations keyed by an arbitrary unique identifier. Each entry moves one subscription (bare GUID) under one management group: either a group of this call (management_group_key) or an existing group (management_group_id). A subscription has exactly one parent, so each subscription_id may appear once."
  type = map(object({
    subscription_id      = string
    management_group_key = optional(string)
    management_group_id  = optional(string)
  }))
  default = {}

  validation {
    condition = alltrue([
      for a in values(var.subscription_associations) :
      (a.management_group_key == null) != (a.management_group_id == null)
    ])
    error_message = "each association must set exactly one of management_group_key (a group of this call) and management_group_id (an existing group)."
  }

  validation {
    condition = alltrue([
      for a in values(var.subscription_associations) :
      can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", a.subscription_id))
    ])
    error_message = "subscription_id must be a bare subscription GUID (8-4-4-4-12 hex), e.g. \"12345678-1234-5678-9012-123456789012\" — not a full \"/subscriptions/<guid>\" ID. azure/subscription outputs this form."
  }

  validation {
    condition = alltrue([
      for a in values(var.subscription_associations) :
      a.management_group_id == null || can(regex("^/providers/[Mm]icrosoft\\.[Mm]anagement/[Mm]anagement[Gg]roups/[^/]+$", a.management_group_id))
    ])
    error_message = "management_group_id must be a management group ID of the form \"/providers/Microsoft.Management/managementGroups/<name>\"."
  }

  validation {
    condition     = length(distinct([for a in values(var.subscription_associations) : lower(a.subscription_id)])) == length(values(var.subscription_associations))
    error_message = "subscription_id must not repeat across entries; a subscription can only have one parent management group."
  }
}
