mock_provider "github" {
  mock_resource "github_organization_settings" {
    defaults = {
      id = "123456789"
    }
  }
}

run "organization_settings" {
  command = plan

  variables {
    settings = {
      billing_email                          = "billing@example.com"
      name                                   = "Example Org"
      default_repository_permission          = "read"
      has_organization_projects              = false
      members_can_create_public_repositories = false
    }
  }

  assert {
    condition     = github_organization_settings.settings.billing_email == "billing@example.com"
    error_message = "billing email carried through"
  }

  assert {
    condition     = github_organization_settings.settings.default_repository_permission == "read"
    error_message = "default repository permission carried through"
  }
}

run "invalid_default_permission" {
  command = plan

  variables {
    settings = {
      billing_email                 = "billing@example.com"
      default_repository_permission = "owner"
    }
  }

  expect_failures = [var.settings]
}
