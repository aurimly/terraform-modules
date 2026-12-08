mock_provider "github" {
  mock_resource "github_repository_file" {
    defaults = {
      id            = "example-repo:.github/CODEOWNERS:main"
      commit_sha    = "abcdef123456"
      sha           = "123456abcdef"
      ref           = "refs/heads/main"
      repository_id = 1
    }
  }
}

run "repository_files" {
  command = plan

  variables {
    files = {
      "example-repo:.github/CODEOWNERS" = {
        repository     = "example-repo"
        file           = ".github/CODEOWNERS"
        content        = "* @example-org/platform\n"
        commit_message = "Managed by Terraform"
      }
      "example-repo:.gitignore" = {
        repository          = "example-repo"
        file                = ".gitignore"
        content             = "**/*.tfstate\n"
        branch              = "main"
        commit_message      = "Managed by Terraform"
        commit_author       = "Terraform"
        commit_email        = "terraform@example.com"
        overwrite_on_create = true
      }
      "example-repo:README.md" = {
        repository = "example-repo"
        file       = "README.md"
        content    = "# Example\n"
        branch     = "docs"
      }
    }
  }

  assert {
    condition     = length(github_repository_file.file) == 3
    error_message = "three repository files expected"
  }

  assert {
    condition     = output.file_paths["example-repo:.github/CODEOWNERS"] == ".github/CODEOWNERS"
    error_message = "file paths keyed by input key"
  }
}

run "author_without_email" {
  command = plan

  variables {
    files = {
      "example-repo:README.md" = {
        repository    = "example-repo"
        file          = "README.md"
        content       = "# Example\n"
        commit_author = "Terraform"
      }
    }
  }

  expect_failures = [var.files]
}

run "duplicate_file" {
  command = plan

  variables {
    files = {
      "first" = {
        repository = "example-repo"
        file       = "README.md"
        content    = "# One\n"
      }
      "second" = {
        repository = "example-repo"
        file       = "README.md"
        content    = "# Two\n"
      }
    }
  }

  expect_failures = [var.files]
}
