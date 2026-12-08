terraform {
  required_providers {
    github = {
      source  = "integrations/github"
      version = ">= 6.11.0"
    }
  }
}

resource "github_actions_organization_permissions" "organization" {
  for_each = var.organization == null ? {} : (
    var.organization.permissions == null ? {} : { organization = var.organization.permissions }
  )

  enabled_repositories = each.value.enabled_repositories
  allowed_actions      = each.value.allowed_actions
  sha_pinning_required = each.value.sha_pinning_required

  dynamic "allowed_actions_config" {
    for_each = each.value.allowed_actions_config != null ? [each.value.allowed_actions_config] : []

    content {
      github_owned_allowed = allowed_actions_config.value.github_owned_allowed
      patterns_allowed     = allowed_actions_config.value.patterns_allowed
      verified_allowed     = allowed_actions_config.value.verified_allowed
    }
  }

  dynamic "enabled_repositories_config" {
    for_each = each.value.enabled_repositories_config != null ? [each.value.enabled_repositories_config] : []

    content {
      repository_ids = enabled_repositories_config.value.repository_ids
    }
  }
}

resource "github_actions_organization_workflow_permissions" "organization" {
  for_each = var.organization == null ? {} : (
    var.organization.workflow_permissions == null ? {} : { organization = var.organization.workflow_permissions }
  )

  organization_slug                = var.organization.organization_slug
  default_workflow_permissions     = each.value.default_workflow_permissions
  can_approve_pull_request_reviews = each.value.can_approve_pull_request_reviews
}

resource "github_actions_repository_permissions" "repository" {
  for_each = {
    for key, repository in var.repositories : key => repository if repository.permissions != null
  }

  repository           = each.value.repository
  enabled              = each.value.permissions.enabled
  allowed_actions      = each.value.permissions.allowed_actions
  sha_pinning_required = each.value.permissions.sha_pinning_required

  dynamic "allowed_actions_config" {
    for_each = each.value.permissions.allowed_actions_config != null ? [each.value.permissions.allowed_actions_config] : []

    content {
      github_owned_allowed = allowed_actions_config.value.github_owned_allowed
      patterns_allowed     = allowed_actions_config.value.patterns_allowed
      verified_allowed     = allowed_actions_config.value.verified_allowed
    }
  }
}

resource "github_workflow_repository_permissions" "repository" {
  for_each = {
    for key, repository in var.repositories : key => repository if repository.workflow_permissions != null
  }

  repository                       = each.value.repository
  default_workflow_permissions     = each.value.workflow_permissions.default_workflow_permissions
  can_approve_pull_request_reviews = each.value.workflow_permissions.can_approve_pull_request_reviews
}

resource "github_actions_repository_access_level" "repository" {
  for_each = {
    for key, repository in var.repositories : key => repository if repository.access_level != null
  }

  repository   = each.value.repository
  access_level = each.value.access_level
}
