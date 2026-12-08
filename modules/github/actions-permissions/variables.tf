variable "organization" {
  description = "Optional organization-wide Actions policy. Null creates nothing."
  type = object({
    organization_slug = optional(string)
    permissions = optional(object({
      enabled_repositories = string
      allowed_actions      = optional(string)
      sha_pinning_required = optional(bool)
      allowed_actions_config = optional(object({
        github_owned_allowed = bool
        patterns_allowed     = optional(list(string))
        verified_allowed     = optional(bool)
      }))
      enabled_repositories_config = optional(object({
        repository_ids = list(number)
      }))
    }))
    workflow_permissions = optional(object({
      default_workflow_permissions     = optional(string, "read")
      can_approve_pull_request_reviews = optional(bool, false)
    }))
  })
  default = null

  validation {
    condition = var.organization == null ? true : (
      var.organization.permissions == null ? true : contains(
        ["all", "none", "selected"], var.organization.permissions.enabled_repositories
      )
    )
    error_message = "enabled_repositories must be one of all, none or selected."
  }

  validation {
    condition = var.organization == null ? true : (
      var.organization.permissions == null ? true : (
        (var.organization.permissions.enabled_repositories == "selected") == (var.organization.permissions.enabled_repositories_config != null)
      )
    )
    error_message = "enabled_repositories_config is required when enabled_repositories is selected and must be null otherwise."
  }

  validation {
    condition = var.organization == null ? true : (
      var.organization.permissions == null ? true : (
        var.organization.permissions.allowed_actions == null ? true : contains(
          ["all", "local_only", "selected"], var.organization.permissions.allowed_actions
        )
      )
    )
    error_message = "allowed_actions must be one of all, local_only or selected."
  }

  validation {
    condition = var.organization == null ? true : (
      var.organization.permissions == null ? true : (
        var.organization.permissions.allowed_actions_config == null ? true : var.organization.permissions.allowed_actions == "selected"
      )
    )
    error_message = "allowed_actions_config may only be set when allowed_actions is selected."
  }

  validation {
    condition = var.organization == null ? true : (
      var.organization.workflow_permissions == null ? true : (
        var.organization.organization_slug != null && contains(
          ["read", "write"], var.organization.workflow_permissions.default_workflow_permissions
        )
      )
    )
    error_message = "organization_slug is required when workflow_permissions is set, and default_workflow_permissions must be read or write."
  }
}

variable "repositories" {
  description = "Map of per-repository Actions settings keyed by an arbitrary stable identifier. Each concern is created only when its object is set."
  type = map(object({
    repository = string
    permissions = optional(object({
      enabled              = optional(bool)
      allowed_actions      = optional(string)
      sha_pinning_required = optional(bool)
      allowed_actions_config = optional(object({
        github_owned_allowed = bool
        patterns_allowed     = optional(list(string))
        verified_allowed     = optional(bool)
      }))
    }))
    workflow_permissions = optional(object({
      default_workflow_permissions     = optional(string)
      can_approve_pull_request_reviews = optional(bool, false)
    }))
    access_level = optional(string)
  }))
  default = {}

  validation {
    condition = alltrue([
      for entry in values(var.repositories) : can(regex("^[-a-zA-Z0-9_.]{1,100}$", entry.repository))
    ])
    error_message = "repository must be a valid GitHub repository name."
  }

  validation {
    condition     = length(distinct([for entry in values(var.repositories) : entry.repository])) == length(var.repositories)
    error_message = "The same repository must not appear under two keys."
  }

  validation {
    condition = alltrue([
      for entry in values(var.repositories) :
      entry.permissions == null ? true : (
        entry.permissions.allowed_actions == null ? true : contains(
          ["all", "local_only", "selected"], entry.permissions.allowed_actions
        )
      )
    ])
    error_message = "Repository allowed_actions must be one of all, local_only or selected."
  }

  validation {
    condition = alltrue([
      for entry in values(var.repositories) :
      entry.permissions == null ? true : (
        entry.permissions.allowed_actions_config == null ? true : entry.permissions.allowed_actions == "selected"
      )
    ])
    error_message = "Repository allowed_actions_config may only be set when allowed_actions is selected."
  }

  validation {
    condition = alltrue([
      for entry in values(var.repositories) :
      entry.workflow_permissions == null ? true : (
        entry.workflow_permissions.default_workflow_permissions == null ? true : contains(
          ["read", "write"], entry.workflow_permissions.default_workflow_permissions
        )
      )
    ])
    error_message = "Repository default_workflow_permissions must be read or write."
  }

  validation {
    condition = alltrue([
      for entry in values(var.repositories) :
      entry.access_level == null ? true : contains(["none", "user", "organization", "enterprise"], entry.access_level)
    ])
    error_message = "access_level must be one of none, user, organization or enterprise."
  }
}
