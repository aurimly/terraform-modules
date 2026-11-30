variable "policies" {
  description = "Map of Cloudlets policies keyed by an arbitrary unique identifier, each with an optional activation. cloudlet_code and is_shared are immutable after creation (is_shared toggling requires a new policy; shared policies cannot be renamed). match_rules and description changes create a new policy version; a configured activation follows the latest version automatically. match_rules is a JSON string of match rules — build it with the per-type Cloudlets rule data sources or jsonencode. activation.associated_properties are property NAMES — required for legacy (non-shared) activations and must not be set for shared ones."
  type = map(object({
    name              = string
    cloudlet_code     = string
    group_id          = string
    description       = optional(string)
    match_rule_format = optional(string)
    match_rules       = optional(string)
    is_shared         = optional(bool, false)
    activation = optional(object({
      network               = string
      associated_properties = optional(list(string))
    }))
  }))

  validation {
    condition = alltrue([for p in var.policies :
      contains(["ALB", "AP", "AS", "CD", "ER", "FR", "IG", "VP"], p.cloudlet_code) && !coalesce(p.is_shared, false)
      ||
      contains(["AP", "AS", "CD", "ER", "FR", "IG"], p.cloudlet_code) && coalesce(p.is_shared, false)
    ])
    error_message = "cloudlet_code must be one of ALB, AP, AS, CD, ER, FR, IG, VP for legacy (is_shared=false) policies, or one of AP, AS, CD, ER, FR, IG for shared (is_shared=true) policies, spelled uppercase as the API returns them."
  }

  validation {
    condition     = alltrue([for p in var.policies : length(trimspace(p.name)) > 0])
    error_message = "name must not be empty or whitespace; it is the policy's identifier and the import key."
  }

  validation {
    condition = alltrue([for p in var.policies :
      p.activation == null || contains(["staging", "production"], p.activation.network)
    ])
    error_message = "activation.network must be staging or production."
  }

  validation {
    condition = alltrue([for p in var.policies :
      p.activation == null ||
      (!p.is_shared && p.activation.associated_properties != null) ||
      (p.is_shared && p.activation.associated_properties == null)
    ])
    error_message = "activation.associated_properties (property names) is required for legacy (non-shared) policies and must not be set for shared policies."
  }
}
