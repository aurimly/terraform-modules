variable "tokens" {
  description = "Map of API tokens (user tokens, /user/tokens) keyed by an arbitrary unique identifier. policies[].resources keys are scope URNs (com.cloudflare.api.account.<id>, com.cloudflare.api.account.zone.<zone_id>, com.cloudflare.api.account.zone.*, com.cloudflare.api.user, com.cloudflare.edge.r2.bucket) mapped to \"*\"; for per-account nested scoping pass the inner scope map as an inline JSON string (see README). permission_groups are user-token permission group IDs (look them up with the cloudflare_api_token_permission_groups_list data source)."
  type = map(object({
    name       = string
    status     = optional(string)
    expires_on = optional(string)
    not_before = optional(string)
    condition = optional(object({
      request_ip = optional(object({
        in     = optional(list(string))
        not_in = optional(list(string))
      }))
    }))
    policies = list(object({
      effect            = string
      permission_groups = list(string)
      resources         = map(string)
    }))
  }))

  validation {
    condition     = alltrue([for t in var.tokens : contains(["active", "disabled", "expired"], t.status) if t.status != null])
    error_message = "status must be active, disabled or expired."
  }

  validation {
    condition     = alltrue([for t in var.tokens : length(trimspace(t.name)) > 0])
    error_message = "name must not be empty or whitespace; it is the token's identifier in the Cloudflare dashboard."
  }

  validation {
    condition = alltrue(flatten([
      for t in var.tokens : [
        for p in t.policies :
        contains(["allow", "deny"], p.effect)
        && length(p.resources) > 0
        && alltrue([for v in p.resources :
          startswith(trimspace(v), "{") ? (can(jsondecode(trimspace(v))) && can({ for k, w in jsondecode(trimspace(v)) : k => w })) : length(trimspace(v)) > 0
        ])
        && p.permission_groups != null
        && length(p.permission_groups) > 0
      ]
    ]))
    error_message = "each policy needs effect allow or deny, a non-empty resources map with non-empty scope values (strings, or nested scope maps as inline JSON), and at least one permission group ID."
  }
}
