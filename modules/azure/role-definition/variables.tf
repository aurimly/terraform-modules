variable "role_definitions" {
  description = "Map of custom role definitions keyed by an arbitrary unique identifier. Each entry creates one azurerm_role_definition at subscription or management group scope. Role assignments are not created here."
  type = map(object({
    name               = string
    scope              = string
    description        = optional(string)
    role_definition_id = optional(string)
    assignable_scopes  = optional(list(string))
    permissions = list(object({
      actions          = optional(list(string), [])
      not_actions      = optional(list(string), [])
      data_actions     = optional(list(string), [])
      not_data_actions = optional(list(string), [])
    }))
  }))
  default = {}

  validation {
    condition = alltrue([
      for r in values(var.role_definitions) :
      length(r.name) > 0 && length(r.name) <= 512
    ])
    error_message = "name must be 1 to 512 characters (Microsoft Learn custom role limit)."
  }

  validation {
    condition     = length(distinct([for r in values(var.role_definitions) : lower(r.name)])) == length(values(var.role_definitions))
    error_message = "name must be unique across entries (case-insensitive); Azure requires custom role names to be unique within the tenant."
  }

  validation {
    condition = alltrue([
      for r in values(var.role_definitions) :
      r.description == null || (length(r.description) > 0 && length(r.description) <= 2048)
    ])
    error_message = "description must be 1 to 2048 characters when set (Microsoft Learn custom role limit); leave it null to omit it."
  }

  validation {
    condition = alltrue([
      for r in values(var.role_definitions) :
      can(regex("^/subscriptions/[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", r.scope)) || can(regex("^/providers/Microsoft\\.Management/managementGroups/[^/]+$", r.scope))
    ])
    error_message = "scope must be a subscription scope (\"/subscriptions/<guid>\") or a management group scope (\"/providers/Microsoft.Management/managementGroups/<name>\")."
  }

  validation {
    condition = alltrue([
      for r in values(var.role_definitions) :
      r.role_definition_id == null || can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", r.role_definition_id))
    ])
    error_message = "role_definition_id must be a GUID (8-4-4-4-12 hex), or null to let Azure generate one."
  }

  validation {
    condition     = length(distinct([for r in values(var.role_definitions) : lower(r.role_definition_id) if r.role_definition_id != null])) == length([for r in values(var.role_definitions) : r.role_definition_id if r.role_definition_id != null])
    error_message = "role_definition_id must not repeat across entries (case-insensitive)."
  }

  validation {
    condition = alltrue([
      for r in values(var.role_definitions) :
      r.assignable_scopes == null || length(r.assignable_scopes) <= 2000
    ])
    error_message = "assignable_scopes is limited to 2000 entries (Microsoft Learn custom role limit)."
  }

  validation {
    condition = alltrue([
      for r in values(var.role_definitions) :
      r.assignable_scopes == null || alltrue([
        for s in r.assignable_scopes :
        s != "/" && !can(regex("\\*", s)) && (startswith(s, "/subscriptions/") || startswith(s, "/providers/Microsoft.Management/managementGroups/"))
      ])
    ])
    error_message = "each assignable scope must not be \"/\", must be wildcard-free, and must start with \"/subscriptions/\" or \"/providers/Microsoft.Management/managementGroups/\"."
  }

  validation {
    condition = alltrue([
      for r in values(var.role_definitions) :
      r.assignable_scopes == null || length([for s in r.assignable_scopes : s if startswith(s, "/providers/Microsoft.Management/managementGroups/")]) <= 1
    ])
    error_message = "assignable_scopes may contain at most one management group scope (Microsoft Learn custom role limit)."
  }

  validation {
    condition = alltrue([
      for r in values(var.role_definitions) : length(r.permissions) > 0
    ])
    error_message = "each role definition needs at least one permissions block; a role that grants nothing is rejected by Azure."
  }

  validation {
    condition = alltrue([
      for r in values(var.role_definitions) :
      anytrue([
        for p in r.permissions : length(p.actions) > 0 || length(p.data_actions) > 0
      ])
    ])
    error_message = "at least one permissions block must allow an action (actions or data_actions non-empty); only not_actions/not_data_actions grants nothing."
  }

  validation {
    condition = alltrue(flatten([
      for r in values(var.role_definitions) : [
        for p in r.permissions : [
          for a in concat(p.actions, p.not_actions, p.data_actions, p.not_data_actions) : length(regexall("\\*", a)) <= 1
        ]
      ]
    ]))
    error_message = "an action string may contain at most one wildcard (Microsoft Learn custom role limit)."
  }
}
