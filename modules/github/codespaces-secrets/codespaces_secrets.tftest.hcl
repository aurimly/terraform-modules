mock_provider "github" {
  mock_resource "github_codespaces_secret" {
    defaults = {
      id         = "example-repo:API_KEY"
      created_at = "2026-01-01T00:00:00Z"
      updated_at = "2026-01-02T00:00:00Z"
    }
  }

  mock_resource "github_codespaces_organization_secret" {
    defaults = {
      id         = "SHARED_TOKEN"
      created_at = "2026-01-01T00:00:00Z"
      updated_at = "2026-01-02T00:00:00Z"
    }
  }
}

run "codespaces_secrets" {
  command = plan

  variables {
    repository_secrets = {
      "example-repo:API_KEY" = {
        repository  = "example-repo"
        secret_name = "API_KEY"
        value       = "example-value"
      }
    }

    organization_secrets = {
      "SHARED_TOKEN" = {
        value                   = "example-shared-value"
        visibility              = "selected"
        selected_repository_ids = [123456789]
      }
      "ALL_REPOS" = {
        value_encrypted = "bW9jaw=="
        visibility      = "all"
      }
    }
  }

  assert {
    condition     = length(github_codespaces_secret.repository_secret) == 1
    error_message = "one repository secret expected"
  }

  assert {
    condition     = length(github_codespaces_organization_secret.organization_secret) == 2
    error_message = "two organization secrets expected"
  }

  assert {
    condition     = output.repository_secret_names["example-repo:API_KEY"] == "API_KEY"
    error_message = "repository secret names keyed by input key"
  }

  assert {
    condition     = output.organization_secret_names["SHARED_TOKEN"] == "SHARED_TOKEN"
    error_message = "organization secret names keyed by secret name"
  }
}

run "value_and_encrypted_value" {
  command = plan

  variables {
    repository_secrets = {
      "example-repo:API_KEY" = {
        repository      = "example-repo"
        secret_name     = "API_KEY"
        value           = "example-value"
        value_encrypted = "bW9jaw=="
      }
    }
  }

  expect_failures = [var.repository_secrets]
}
