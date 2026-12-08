mock_provider "github" {
  mock_resource "github_actions_organization_permissions" {
    defaults = {
      id = "example-org"
    }
  }

  mock_resource "github_actions_organization_workflow_permissions" {
    defaults = {
      id = "example-org"
    }
  }

  mock_resource "github_actions_repository_permissions" {
    defaults = {
      id = "example-repo"
    }
  }

  mock_resource "github_workflow_repository_permissions" {
    defaults = {
      id = "example-repo"
    }
  }

  mock_resource "github_actions_repository_access_level" {
    defaults = {
      id = "example-repo"
    }
  }
}

run "actions_permissions" {
  command = plan

  variables {
    organization = {
      organization_slug = "example-org"
      permissions = {
        enabled_repositories = "selected"
        enabled_repositories_config = {
          repository_ids = [123456789]
        }
        allowed_actions = "selected"
        allowed_actions_config = {
          github_owned_allowed = true
          patterns_allowed     = ["actions/checkout@*"]
          verified_allowed     = true
        }
        sha_pinning_required = true
      }
      workflow_permissions = {
        default_workflow_permissions     = "read"
        can_approve_pull_request_reviews = false
      }
    }

    repositories = {
      "example-repo" = {
        repository = "example-repo"
        permissions = {
          enabled         = true
          allowed_actions = "selected"
          allowed_actions_config = {
            github_owned_allowed = true
          }
        }
        workflow_permissions = {
          default_workflow_permissions = "read"
        }
        access_level = "organization"
      }
      "example-other" = {
        repository = "example-other"
        permissions = {
          allowed_actions = "all"
        }
      }
    }
  }

  assert {
    condition     = length(github_actions_organization_permissions.organization) == 1
    error_message = "one organization permissions resource expected"
  }

  assert {
    condition     = length(github_actions_organization_workflow_permissions.organization) == 1
    error_message = "one organization workflow permissions resource expected"
  }

  assert {
    condition     = length(github_actions_repository_permissions.repository) == 2
    error_message = "two repository permissions resources expected"
  }

  assert {
    condition     = length(github_workflow_repository_permissions.repository) == 1
    error_message = "one repository workflow permissions resource expected"
  }

  assert {
    condition     = length(github_actions_repository_access_level.repository) == 1
    error_message = "one repository access level resource expected"
  }

  assert {
    condition     = length(output.repository_permissions_ids) == 2
    error_message = "repository permissions IDs keyed per repository"
  }
}

run "selected_without_allowed_config" {
  command = plan

  variables {
    organization = {
      permissions = {
        enabled_repositories = "all"
        allowed_actions      = "selected"
      }
    }

    repositories = {
      "example-repo" = {
        repository = "example-repo"
        permissions = {
          allowed_actions = "selected"
        }
      }
    }
  }

  assert {
    condition     = length(github_actions_organization_permissions.organization) == 1
    error_message = "organization permissions accept selected without an allowed-actions config"
  }

  assert {
    condition     = length(github_actions_repository_permissions.repository) == 1
    error_message = "repository permissions accept selected without an allowed-actions config"
  }
}

run "selected_without_config" {
  command = plan

  variables {
    organization = {
      permissions = {
        enabled_repositories = "selected"
      }
    }
  }

  expect_failures = [var.organization]
}

run "repo_config_without_selected" {
  command = plan

  variables {
    repositories = {
      "example-repo" = {
        repository = "example-repo"
        permissions = {
          allowed_actions = "all"
          allowed_actions_config = {
            github_owned_allowed = true
          }
        }
      }
    }
  }

  expect_failures = [var.repositories]
}
