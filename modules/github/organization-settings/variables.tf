variable "settings" {
  description = "Organization settings. billing_email is required by the provider; every other attribute left null falls back to the provider default (listed in the README), which is then written to GitHub on apply."
  type = object({
    billing_email    = string
    company          = optional(string)
    blog             = optional(string)
    email            = optional(string)
    twitter_username = optional(string)
    location         = optional(string)
    name             = optional(string)
    description      = optional(string)

    has_organization_projects = optional(bool)
    has_repository_projects   = optional(bool)

    default_repository_permission = optional(string)

    members_can_create_repositories          = optional(bool)
    members_can_create_internal_repositories = optional(bool)
    members_can_create_private_repositories  = optional(bool)
    members_can_create_public_repositories   = optional(bool)
    members_can_create_pages                 = optional(bool)
    members_can_create_public_pages          = optional(bool)
    members_can_create_private_pages         = optional(bool)
    members_can_fork_private_repositories    = optional(bool)

    web_commit_signoff_required = optional(bool)

    advanced_security_enabled_for_new_repositories               = optional(bool)
    dependabot_alerts_enabled_for_new_repositories               = optional(bool)
    dependabot_security_updates_enabled_for_new_repositories     = optional(bool)
    dependency_graph_enabled_for_new_repositories                = optional(bool)
    secret_scanning_enabled_for_new_repositories                 = optional(bool)
    secret_scanning_push_protection_enabled_for_new_repositories = optional(bool)
  })

  validation {
    condition = var.settings.default_repository_permission == null || contains(
      ["read", "write", "admin", "none"], var.settings.default_repository_permission
    )
    error_message = "default_repository_permission must be one of read, write, admin or none."
  }

  validation {
    condition     = can(regex("^[^@\\s]+@[^@\\s]+$", var.settings.billing_email))
    error_message = "billing_email must look like an email address."
  }
}
