variable "policy_sets" {
  description = "Map of Image & Video Manager policy sets keyed by an arbitrary stable identifier. Each entry creates one akamai_imaging_policy_set; the contract ID may carry the provider-tolerated `ctr_` prefix."
  type = map(object({
    contract_id = string
    name        = string
    region      = string
    type        = string
  }))
  default = {}

  validation {
    condition     = alltrue([for s in values(var.policy_sets) : length(trimspace(s.name)) > 0])
    error_message = "Every policy set needs a non-blank name."
  }

  validation {
    condition = alltrue([
      for s in values(var.policy_sets) :
      contains(["US", "EMEA", "ASIA", "AUSTRALIA", "JAPAN", "CHINA"], s.region)
    ])
    error_message = "policy_sets[*].region must be one of US, EMEA, ASIA, AUSTRALIA, JAPAN or CHINA (the provider does not validate it)."
  }

  validation {
    condition     = alltrue([for s in values(var.policy_sets) : contains(["IMAGE", "VIDEO"], s.type)])
    error_message = "policy_sets[*].type must be IMAGE or VIDEO."
  }
}

variable "policies" {
  description = "Map of Image & Video Manager policies keyed by an arbitrary stable identifier. Each entry creates one akamai_imaging_policy_image or akamai_imaging_policy_video, resolved from the policy set's type unless type is set explicitly. Attach to an in-module policy set with policy_set_key, or to an existing set with policyset_id + contract_id + type."
  type = map(object({
    policy_set_key         = optional(string)
    policyset_id           = optional(string)
    contract_id            = optional(string)
    policy_id              = string
    type                   = optional(string)
    json                   = string
    activate_on_production = optional(bool, false)
  }))
  default = {}

  validation {
    condition = alltrue([
      for p in values(var.policies) :
      (p.policy_set_key == null) != (p.policyset_id == null)
    ])
    error_message = "Each policy must set exactly one of policy_set_key or policyset_id."
  }

  validation {
    condition = alltrue([
      for p in values(var.policies) :
      p.policy_set_key == null || contains(keys(var.policy_sets), p.policy_set_key)
    ])
    error_message = "Every policies[*].policy_set_key must name an entry of policy_sets."
  }

  validation {
    condition = alltrue([
      for p in values(var.policies) :
      p.policyset_id == null || p.contract_id != null
    ])
    error_message = "A policy attached by policyset_id needs an explicit contract_id."
  }

  validation {
    condition = alltrue([
      for p in values(var.policies) :
      !can(regex("^ctr_", coalesce(p.contract_id, "")))
    ])
    error_message = "policies[*].contract_id must be the bare contract ID (no ctr_ prefix); the provider does not trim it for policy resources."
  }

  validation {
    condition = alltrue([
      for p in values(var.policies) :
      p.policyset_id == null || p.type != null
    ])
    error_message = "A policy attached by policyset_id needs an explicit type (IMAGE or VIDEO); the module cannot derive it from an external set."
  }

  validation {
    condition = alltrue([
      for p in values(var.policies) :
      p.policy_set_key == null || p.contract_id == null ||
      !contains(keys(var.policy_sets), p.policy_set_key) ||
      trimprefix(p.contract_id, "ctr_") == trimprefix(var.policy_sets[p.policy_set_key].contract_id, "ctr_")
    ])
    error_message = "A keyed policy's contract_id must match the referenced policy set's contract (after stripping the optional ctr_ prefix)."
  }

  validation {
    condition = alltrue([
      for p in values(var.policies) :
      p.type == null || p.policy_set_key == null || try(var.policy_sets[p.policy_set_key].type, null) == p.type
    ])
    error_message = "policies[*].type must match the referenced policy set's type when both are set."
  }

  validation {
    condition     = alltrue([for p in values(var.policies) : p.type == null || contains(["IMAGE", "VIDEO"], p.type)])
    error_message = "policies[*].type must be IMAGE or VIDEO when set."
  }

  validation {
    condition     = alltrue([for p in values(var.policies) : length(trimspace(p.policy_id)) > 0])
    error_message = "Every policy needs a non-blank policy_id (e.g. `.auto` or a named policy)."
  }

  validation {
    condition = alltrue([
      for p in values(var.policies) :
      length(trimspace(p.json)) > 0 && can(keys(jsondecode(p.json)))
    ])
    error_message = "policies[*].json must be a non-empty JSON object."
  }
}
