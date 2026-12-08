mock_provider "github" {
  mock_resource "github_dependabot_secret" {
    defaults = {
      id         = "example-repo:DEPENDABOT_TOKEN"
      created_at = "2026-01-01T00:00:00Z"
      updated_at = "2026-01-02T00:00:00Z"
    }
  }

  mock_resource "github_dependabot_organization_secret" {
    defaults = {
      id         = "SHARED_DEPENDABOT_TOKEN"
      created_at = "2026-01-01T00:00:00Z"
      updated_at = "2026-01-02T00:00:00Z"
    }
  }

  mock_resource "github_dependabot_organization_secret_repositories" {
    defaults = {
      id = "SHARED_DEPENDABOT_TOKEN"
    }
  }
}

run "dependabot_secrets" {
  command = plan

  variables {
    repository_secrets = {
      "example-repo:DEPENDABOT_TOKEN" = {
        repository  = "example-repo"
        secret_name = "DEPENDABOT_TOKEN"
        value       = "example-value"
      }
    }

    organization_secrets = {
      "SHARED_DEPENDABOT_TOKEN" = {
        value                   = "example-shared-value"
        visibility              = "selected"
        selected_repository_ids = [123456789]
      }
      "ALL_REPOS" = {
        value_encrypted = "bW9jaw=="
        key_id          = "example-key-id"
        visibility      = "all"
      }
    }
  }

  assert {
    condition     = length(github_dependabot_secret.repository_secret) == 1
    error_message = "one repository secret expected"
  }

  assert {
    condition     = length(github_dependabot_organization_secret.organization_secret) == 2
    error_message = "two organization secrets expected"
  }

  assert {
    condition     = length(github_dependabot_organization_secret_repositories.organization_secret_repositories) == 1
    error_message = "one organization allow-list expected"
  }

  assert {
    condition     = output.repository_secret_names["example-repo:DEPENDABOT_TOKEN"] == "DEPENDABOT_TOKEN"
    error_message = "repository secret names keyed by input key"
  }
}

run "encrypted_without_key" {
  command = plan

  variables {
    repository_secrets = {
      "example-repo:DEPENDABOT_TOKEN" = {
        repository      = "example-repo"
        secret_name     = "DEPENDABOT_TOKEN"
        value_encrypted = "bW9jaw=="
      }
    }
  }

  expect_failures = [var.repository_secrets]
}
