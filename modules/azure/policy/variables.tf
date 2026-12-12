variable "policy_definitions" {
  description = "Map of custom policy definitions keyed by an arbitrary unique identifier. policy_type is always Custom (built-in definitions are read-only in Azure). management_group_id null means the definition is created in the provider subscription."
  type = map(object({
    name                = string
    display_name        = string
    policy_rule         = string
    description         = optional(string)
    mode                = optional(string, "All")
    management_group_id = optional(string)
    parameters          = optional(string)
    metadata            = optional(string)
  }))
  default = {}

  validation {
    condition = alltrue([
      for d in values(var.policy_definitions) :
      can(regex("^[^#<>%&:\\\\?/]{1,64}$", d.name)) && !can(regex("(\\.| )$", d.name))
    ])
    error_message = "name must be 1 to 64 characters, must not contain any of # < > % & : \\ ? /, and must not end with a period or space (Microsoft Learn policy naming rules)."
  }

  validation {
    condition = alltrue([
      for d in values(var.policy_definitions) : length(d.display_name) > 0 && length(d.display_name) <= 128
    ])
    error_message = "display_name must be 1 to 128 characters."
  }

  validation {
    condition = alltrue([
      for d in values(var.policy_definitions) :
      contains(["All", "Indexed", "Microsoft.ContainerService.Data", "Microsoft.CustomerLockbox.Data", "Microsoft.DataCatalog.Data", "Microsoft.KeyVault.Data", "Microsoft.Kubernetes.Data", "Microsoft.MachineLearningServices.Data", "Microsoft.Network.Data", "Microsoft.Synapse.Data"], d.mode)
    ])
    error_message = "mode must be one of the provider's ten policy modes (case-sensitive); only All and Indexed are reliably valid for custom definitions."
  }

  validation {
    condition = alltrue([
      for d in values(var.policy_definitions) :
      can(jsondecode(d.policy_rule)["if"]) && can(jsondecode(d.policy_rule)["then"])
    ])
    error_message = "policy_rule must be a JSON object with \"if\" and \"then\" keys."
  }

  validation {
    condition = alltrue([
      for d in values(var.policy_definitions) :
      (d.parameters == null || can(jsondecode(d.parameters))) && (d.metadata == null || can(jsondecode(d.metadata)))
    ])
    error_message = "parameters and metadata must be valid JSON strings when set."
  }

  validation {
    condition = alltrue([
      for d in values(var.policy_definitions) :
      d.management_group_id == null || can(regex("^/providers/[Mm]icrosoft\\.[Mm]anagement/[Mm]anagement[Gg]roups/[^/]+$", d.management_group_id))
    ])
    error_message = "management_group_id must be a management group ID (\"/providers/Microsoft.Management/managementGroups/<name>\") or null for the provider subscription."
  }

  validation {
    condition     = length(distinct([for d in values(var.policy_definitions) : "${lower(coalesce(d.management_group_id, "provider-subscription"))}|${lower(d.name)}"])) == length(values(var.policy_definitions))
    error_message = "name must be unique within the same scope (case-insensitive); null management_group_id counts as one scope."
  }
}

variable "policy_set_definitions" {
  description = "Map of custom policy set definitions (initiatives) keyed by an arbitrary unique identifier. management_group_id null creates a subscription-scoped set (in the provider's subscription); a management group ID creates an azurerm_management_group_policy_set_definition."
  type = map(object({
    name                = string
    display_name        = string
    description         = optional(string)
    management_group_id = optional(string)
    parameters          = optional(string)
    metadata            = optional(string)
    definition_groups = optional(map(object({
      name                            = string
      display_name                    = optional(string)
      category                        = optional(string)
      description                     = optional(string)
      additional_metadata_resource_id = optional(string)
    })), {})
    definition_references = map(object({
      policy_definition_id  = optional(string)
      policy_definition_key = optional(string)
      reference_id          = optional(string)
      parameter_values      = optional(string)
      policy_group_names    = optional(set(string), [])
      version               = optional(string)
    }))
  }))
  default = {}

  validation {
    condition = alltrue([
      for s in values(var.policy_set_definitions) :
      can(regex("^[^#<>%&:\\\\?/]{1,64}$", s.name)) && !can(regex("(\\.| )$", s.name))
    ])
    error_message = "name must be 1 to 64 characters, must not contain any of # < > % & : \\ ? /, and must not end with a period or space (Microsoft Learn policy naming rules)."
  }

  validation {
    condition = alltrue([
      for s in values(var.policy_set_definitions) : length(s.display_name) > 0 && length(s.display_name) <= 128
    ])
    error_message = "display_name must be 1 to 128 characters."
  }

  validation {
    condition = alltrue([
      for s in values(var.policy_set_definitions) : length(s.definition_references) > 0
    ])
    error_message = "a policy set definition needs at least one definition_references entry (provider minimum)."
  }

  validation {
    condition = alltrue([
      for s in values(var.policy_set_definitions) : alltrue([
        for r in values(s.definition_references) :
        (r.policy_definition_id == null) != (r.policy_definition_key == null)
      ])
    ])
    error_message = "each definition reference must set exactly one of policy_definition_id (an existing definition) and policy_definition_key (a definition of this call)."
  }

  validation {
    condition = alltrue([
      for s in values(var.policy_set_definitions) : alltrue([
        for r in values(s.definition_references) :
        r.policy_definition_id == null || can(regex("^(/.*)?/providers/[Mm]icrosoft\\.[Aa]uthorization/policy[Dd]efinitions/[^/]+$", r.policy_definition_id))
      ])
    ])
    error_message = "a reference's policy_definition_id must be a policy definition ID (\".../providers/Microsoft.Authorization/policyDefinitions/<name>\")."
  }

  validation {
    condition = alltrue([
      for s in values(var.policy_set_definitions) : alltrue([
        for r in values(s.definition_references) :
        r.version == null || can(regex("^([1-9]\\d*)\\.(\\d+|\\*)(\\.\\*(-preview)?)?$", r.version))
      ])
    ])
    error_message = "version must match the provider's pattern {major}.{minor}[.*][-preview], e.g. 1.0 or 1.0.*."
  }

  validation {
    condition = alltrue([
      for s in values(var.policy_set_definitions) :
      length(distinct([for r in values(s.definition_references) : r.reference_id if r.reference_id != null])) == length([for r in values(s.definition_references) : r.reference_id if r.reference_id != null])
    ])
    error_message = "reference_id must be unique within a policy set definition."
  }

  validation {
    condition = alltrue([
      for s in values(var.policy_set_definitions) : alltrue([
        for r in values(s.definition_references) : alltrue([
          for g in r.policy_group_names : contains([for dg in values(s.definition_groups) : dg.name], g)
        ])
      ])
    ])
    error_message = "each policy_group_names entry must be the name of a definition_groups entry of the same set."
  }

  validation {
    condition = alltrue([
      for s in values(var.policy_set_definitions) :
      (s.parameters == null || can(jsondecode(s.parameters))) &&
      (s.metadata == null || can(jsondecode(s.metadata))) &&
      alltrue([for r in values(s.definition_references) : r.parameter_values == null || can(jsondecode(r.parameter_values))])
    ])
    error_message = "parameters, metadata and parameter_values must be valid JSON strings when set."
  }

  validation {
    condition = alltrue([
      for s in values(var.policy_set_definitions) :
      s.management_group_id == null || can(regex("^/providers/[Mm]icrosoft\\.[Mm]anagement/[Mm]anagement[Gg]roups/[^/]+$", s.management_group_id))
    ])
    error_message = "management_group_id must be a management group ID (\"/providers/Microsoft.Management/managementGroups/<name>\") or null for the provider subscription."
  }
}

variable "policy_assignments" {
  description = "Map of policy assignments keyed by an arbitrary unique identifier. scope_type selects the resource type (management_group, subscription, resource_group) and scope_id is the full ARM scope ID. Exactly one of policy_definition_id, policy_definition_key and policy_set_definition_key must be set."
  type = map(object({
    name                      = string
    scope_type                = string
    scope_id                  = string
    policy_definition_id      = optional(string)
    policy_definition_key     = optional(string)
    policy_set_definition_key = optional(string)
    display_name              = optional(string)
    description               = optional(string)
    enforce                   = optional(bool, true)
    location                  = optional(string)
    parameters                = optional(string)
    metadata                  = optional(string)
    not_scopes                = optional(list(string), [])
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string), [])
    }))
    non_compliance_messages = optional(list(object({
      content                        = string
      policy_definition_reference_id = optional(string)
    })), [])
    overrides = optional(list(object({
      value = string
      selectors = optional(list(object({
        kind   = optional(string, "policyDefinitionReferenceId")
        in     = optional(list(string), [])
        not_in = optional(list(string), [])
      })), [])
    })), [])
    resource_selectors = optional(list(object({
      name = optional(string)
      selectors = list(object({
        kind   = string
        in     = optional(list(string), [])
        not_in = optional(list(string), [])
      }))
    })), [])
  }))
  default = {}

  validation {
    condition = alltrue([
      for a in values(var.policy_assignments) :
      contains(["management_group", "subscription", "resource_group"], a.scope_type)
    ])
    error_message = "scope_type must be one of \"management_group\", \"subscription\" or \"resource_group\"."
  }

  validation {
    condition = alltrue([
      for a in values(var.policy_assignments) :
      a.scope_type == "management_group" ? can(regex("(?i)^/providers/Microsoft\\.Management/managementGroups/[^/]+$", a.scope_id)) :
      a.scope_type == "subscription" ? can(regex("(?i)^/subscriptions/[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", a.scope_id)) :
      a.scope_type == "resource_group" ? can(regex("(?i)^/subscriptions/[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}/resourceGroups/[^/]+$", a.scope_id)) :
      false
    ])
    error_message = "scope_id must match its scope_type: a management group ID, \"/subscriptions/<guid>\", or \"/subscriptions/<guid>/resourceGroups/<name>\"."
  }

  validation {
    condition = alltrue([
      for a in values(var.policy_assignments) :
      (a.scope_type == "management_group" ? can(regex("^[^#<>%&:\\\\?/]{1,24}$", a.name)) : can(regex("^[^#<>%&:\\\\?/]{1,64}$", a.name))) && !can(regex("(\\.| )$", a.name))
    ])
    error_message = "name is limited to 24 characters at management group scope and 64 elsewhere, must not contain any of # < > % & : \\ ? /, and must not end with a period or space."
  }

  validation {
    condition = alltrue([
      for a in values(var.policy_assignments) : !can(regex("^\\s+$", a.name))
    ])
    error_message = "name must not consist only of whitespace."
  }

  validation {
    condition = alltrue([
      for a in values(var.policy_assignments) :
      length([for v in [a.policy_definition_id, a.policy_definition_key, a.policy_set_definition_key] : v if v != null]) == 1
    ])
    error_message = "each assignment must set exactly one of policy_definition_id, policy_definition_key and policy_set_definition_key."
  }

  validation {
    condition = alltrue([
      for a in values(var.policy_assignments) :
      a.policy_definition_id == null || can(regex("^(/.*)?/providers/[Mm]icrosoft\\.[Aa]uthorization/policy[Dd]efinitions/[^/]+$", a.policy_definition_id)) || can(regex("^(/.*)?/providers/[Mm]icrosoft\\.[Aa]uthorization/policy[Ss]et[Dd]efinitions/[^/]+$", a.policy_definition_id))
    ])
    error_message = "policy_definition_id must be a policy definition or policy set definition ID."
  }

  validation {
    condition = alltrue([
      for a in values(var.policy_assignments) :
      a.identity == null || contains(["SystemAssigned", "UserAssigned"], a.identity.type)
    ])
    error_message = "identity.type must be \"SystemAssigned\" or \"UserAssigned\"."
  }

  validation {
    condition = alltrue([
      for a in values(var.policy_assignments) :
      a.identity == null || a.identity.type != "UserAssigned" || length(a.identity.identity_ids) > 0
    ])
    error_message = "identity.type \"UserAssigned\" requires at least one identity_ids entry."
  }

  validation {
    condition = alltrue([
      for a in values(var.policy_assignments) :
      a.identity == null || a.identity.type != "SystemAssigned" || length(a.identity.identity_ids) == 0
    ])
    error_message = "identity_ids can only be set when identity.type is \"UserAssigned\"."
  }

  validation {
    condition = alltrue([
      for a in values(var.policy_assignments) : alltrue([
        for id in(a.identity == null ? [] : a.identity.identity_ids) :
        can(regex("^/subscriptions/[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}/resourceGroups/[^/]+/providers/Microsoft\\.ManagedIdentity/userAssignedIdentities/[^/]+$", id))
      ])
    ])
    error_message = "identity_ids entries must be user-assigned identity resource IDs (\"/subscriptions/<guid>/resourceGroups/<rg>/providers/Microsoft.ManagedIdentity/userAssignedIdentities/<name>\")."
  }

  validation {
    condition = alltrue([
      for a in values(var.policy_assignments) : a.identity == null || a.location != null
    ])
    error_message = "location must be set when identity is set (the provider requires it for the assignment identity)."
  }

  validation {
    condition = alltrue([
      for a in values(var.policy_assignments) :
      a.display_name == null || (length(a.display_name) > 0 && length(a.display_name) <= 128)
    ])
    error_message = "display_name must be 1 to 128 characters when set."
  }

  validation {
    condition = alltrue([
      for a in values(var.policy_assignments) :
      (a.parameters == null || can(jsondecode(a.parameters))) && (a.metadata == null || can(jsondecode(a.metadata)))
    ])
    error_message = "parameters and metadata must be valid JSON strings when set."
  }

  validation {
    condition = alltrue([
      for a in values(var.policy_assignments) : alltrue([
        for m in a.non_compliance_messages :
        length(m.content) > 0 && (m.policy_definition_reference_id == null || length(m.policy_definition_reference_id) > 0)
      ])
    ])
    error_message = "non_compliance_messages content and policy_definition_reference_id must not be empty when set."
  }

  validation {
    condition = alltrue([
      for a in values(var.policy_assignments) : alltrue([
        for o in a.overrides :
        length(o.value) > 0 && alltrue([
          for s in o.selectors :
          contains(["resourceLocation", "policyDefinitionReferenceId"], s.kind) && !(length(s.in) > 0 && length(s.not_in) > 0)
        ])
      ])
    ])
    error_message = "overrides value must not be empty, selectors kind must be \"resourceLocation\" or \"policyDefinitionReferenceId\", and a selector cannot set both in and not_in."
  }

  validation {
    condition = alltrue([
      for a in values(var.policy_assignments) : alltrue([
        for r in a.resource_selectors : length(r.selectors) > 0 && alltrue([
          for s in r.selectors :
          contains(["resourceLocation", "resourceType", "resourceWithoutLocation"], s.kind) &&
          length(s.in) <= 50 && length(s.not_in) <= 50 &&
          !(length(s.in) > 0 && length(s.not_in) > 0)
        ])
      ])
    ])
    error_message = "resource_selectors needs at least one selector per entry; kind must be \"resourceLocation\", \"resourceType\" or \"resourceWithoutLocation\"; in/not_in are limited to 50 values and cannot both be set."
  }

  validation {
    condition     = length(distinct([for a in values(var.policy_assignments) : "${lower(a.scope_type)}|${lower(a.scope_id)}|${lower(a.name)}"])) == length(values(var.policy_assignments))
    error_message = "the combination of scope_type, scope_id and name must be unique across assignments (case-insensitive); it is the Azure resource identity."
  }
}

variable "policy_exemptions" {
  description = "Map of policy exemptions keyed by an arbitrary unique identifier. scope_type/scope_id select the exemption scope; exactly one of policy_assignment_id and policy_assignment_key must be set."
  type = map(object({
    name                            = string
    scope_type                      = string
    scope_id                        = string
    exemption_category              = string
    policy_assignment_id            = optional(string)
    policy_assignment_key           = optional(string)
    display_name                    = optional(string)
    description                     = optional(string)
    expires_on                      = optional(string)
    policy_definition_reference_ids = optional(list(string), [])
    metadata                        = optional(string)
  }))
  default = {}

  validation {
    condition = alltrue([
      for e in values(var.policy_exemptions) :
      contains(["management_group", "subscription", "resource_group"], e.scope_type)
    ])
    error_message = "scope_type must be one of \"management_group\", \"subscription\" or \"resource_group\"."
  }

  validation {
    condition = alltrue([
      for e in values(var.policy_exemptions) :
      e.scope_type == "management_group" ? can(regex("(?i)^/providers/Microsoft\\.Management/managementGroups/[^/]+$", e.scope_id)) :
      e.scope_type == "subscription" ? can(regex("(?i)^/subscriptions/[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", e.scope_id)) :
      e.scope_type == "resource_group" ? can(regex("(?i)^/subscriptions/[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}/resourceGroups/[^/]+$", e.scope_id)) :
      false
    ])
    error_message = "scope_id must match its scope_type: a management group ID, \"/subscriptions/<guid>\", or \"/subscriptions/<guid>/resourceGroups/<name>\"."
  }

  validation {
    condition = alltrue([
      for e in values(var.policy_exemptions) :
      can(regex("^[^#<>%&:\\\\?/]{1,64}$", e.name)) && !can(regex("(\\.| )$", e.name))
    ])
    error_message = "name must be 1 to 64 characters, must not contain any of # < > % & : \\ ? /, and must not end with a period or space."
  }

  validation {
    condition = alltrue([
      for e in values(var.policy_exemptions) : contains(["Waiver", "Mitigated"], e.exemption_category)
    ])
    error_message = "exemption_category must be \"Waiver\" or \"Mitigated\" (case-sensitive)."
  }

  validation {
    condition = alltrue([
      for e in values(var.policy_exemptions) : (e.policy_assignment_id == null) != (e.policy_assignment_key == null)
    ])
    error_message = "each exemption must set exactly one of policy_assignment_id and policy_assignment_key."
  }

  validation {
    condition = alltrue([
      for e in values(var.policy_exemptions) :
      e.policy_assignment_id == null || can(regex("^(/.*)?/providers/[Mm]icrosoft\\.[Aa]uthorization/policy[Aa]ssignments/[^/]+$", e.policy_assignment_id))
    ])
    error_message = "policy_assignment_id must be a policy assignment ID (\".../providers/Microsoft.Authorization/policyAssignments/<name>\")."
  }

  validation {
    condition = alltrue([
      for e in values(var.policy_exemptions) :
      e.expires_on == null || can(regex("^\\d{4}-\\d{2}-\\d{2}(T\\d{2}:\\d{2}(:\\d{2}(\\.\\d+)?)?(Z|[+-]\\d{2}:?\\d{2})?)?$", e.expires_on))
    ])
    error_message = "expires_on must be an ISO 8601 date or date-time (e.g. \"2027-01-01\" or \"2027-01-01T00:00:00Z\")."
  }

  validation {
    condition = alltrue([
      for e in values(var.policy_exemptions) :
      e.display_name == null || (length(e.display_name) > 0 && length(e.display_name) <= 128)
    ])
    error_message = "display_name must be 1 to 128 characters when set."
  }

  validation {
    condition = alltrue([
      for e in values(var.policy_exemptions) :
      e.description == null || (length(e.description) > 0 && length(e.description) <= 512)
    ])
    error_message = "description must be 1 to 512 characters when set."
  }

  validation {
    condition = alltrue([
      for e in values(var.policy_exemptions) : alltrue([
        for id in e.policy_definition_reference_ids : length(id) > 0
      ])
    ])
    error_message = "policy_definition_reference_ids entries must not be empty."
  }

  validation {
    condition = alltrue([
      for e in values(var.policy_exemptions) : e.metadata == null || can(jsondecode(e.metadata))
    ])
    error_message = "metadata must be a valid JSON string when set."
  }

  validation {
    condition     = length(distinct([for e in values(var.policy_exemptions) : "${lower(e.scope_type)}|${lower(e.scope_id)}|${lower(e.name)}"])) == length(values(var.policy_exemptions))
    error_message = "the combination of scope_type, scope_id and name must be unique across exemptions (case-insensitive); it is the Azure resource identity."
  }
}
