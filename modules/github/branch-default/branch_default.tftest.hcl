mock_provider "github" {
  mock_resource "github_branch_default" {
    defaults = {
      id            = "example-repo"
      repository_id = 1
    }
  }
}

run "default_branches" {
  command = plan

  variables {
    default_branches = {
      "example-repo" = {
        branch = "main"
      }
      "example-legacy" = {
        branch          = "trunk"
        rename          = true
        wait_for_rename = true
      }
    }
  }

  assert {
    condition     = length(github_branch_default.default_branch) == 2
    error_message = "two default-branch resources expected"
  }

  assert {
    condition     = output.default_branches["example-repo"] == "main"
    error_message = "default branch keyed by repository"
  }

  assert {
    condition     = output.default_branches["example-legacy"] == "trunk"
    error_message = "renamed default branch keyed by repository"
  }
}

run "wait_without_rename" {
  command = plan

  variables {
    default_branches = {
      "example-repo" = {
        branch          = "main"
        wait_for_rename = true
      }
    }
  }

  expect_failures = [var.default_branches]
}
