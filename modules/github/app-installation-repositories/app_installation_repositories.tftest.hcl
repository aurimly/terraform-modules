mock_provider "github" {
  mock_resource "github_app_installation_repositories" {
    defaults = {
      id = "example-installation"
    }
  }
}

run "empty_installations" {
  command = plan

  variables {
    installations = {}
  }

  assert {
    condition     = length(github_app_installation_repositories.installation) == 0
    error_message = "no installation resources expected for an empty map"
  }

  assert {
    condition     = length(output.installation_ids) == 0 && length(output.selected_repositories) == 0 && length(output.ids) == 0
    error_message = "all outputs must be empty maps"
  }
}

run "multiple_installations" {
  command = plan

  override_data {
    target = data.github_repository.selected["example-api"]
    values = {
      full_name = "example-org/Example-API"
    }
  }

  override_data {
    target = data.github_repository.selected["example-site"]
    values = {
      full_name = "example-org/example-site"
    }
  }

  override_data {
    target = data.github_repository.selected["example-docs"]
    values = {
      full_name = "example-org/example-docs"
    }
  }

  override_resource {
    target = github_app_installation_repositories.installation["workers"]
    values = {
      id = "installation-workers-id"
    }
  }

  override_resource {
    target = github_app_installation_repositories.installation["pages"]
    values = {
      id = "installation-pages-id"
    }
  }

  variables {
    installations = {
      "workers" = {
        installation_id       = "100001"
        selected_repositories = ["example-site", "example-api"]
      }
      "pages" = {
        installation_id       = "100002"
        selected_repositories = ["example-docs"]
      }
    }
  }

  assert {
    condition     = length(github_app_installation_repositories.installation) == 2
    error_message = "two installation resources expected"
  }

  assert {
    condition     = github_app_installation_repositories.installation["workers"].installation_id == "100001" && github_app_installation_repositories.installation["pages"].installation_id == "100002"
    error_message = "installation IDs must map to their resource keys"
  }

  assert {
    condition     = github_app_installation_repositories.installation["workers"].selected_repositories == toset(["Example-API", "example-site"])
    error_message = "selected repositories must be sent as a set using GitHub's canonical repository names"
  }

  assert {
    condition     = output.installation_ids["workers"] == "100001" && output.installation_ids["pages"] == "100002"
    error_message = "installation_ids output must be keyed like the input map"
  }

  assert {
    condition     = length(output.selected_repositories["workers"]) == 2 && output.selected_repositories["workers"][0] == "Example-API" && output.selected_repositories["workers"][1] == "example-site" && length(output.selected_repositories["pages"]) == 1 && output.selected_repositories["pages"][0] == "example-docs"
    error_message = "selected_repositories output must be sorted, canonical and keyed like the input map"
  }

  assert {
    condition     = output.ids["workers"] == "installation-workers-id" && output.ids["pages"] == "installation-pages-id"
    error_message = "ids output must preserve distinct resource IDs keyed like the input map"
  }
}

run "duplicate_installation_id" {
  command = plan

  variables {
    installations = {
      "one" = {
        installation_id       = "100001"
        selected_repositories = ["example-one"]
      }
      "two" = {
        installation_id       = "100001"
        selected_repositories = ["example-two"]
      }
    }
  }

  expect_failures = [var.installations]
}

run "leading_zero_installation_id" {
  command = plan

  variables {
    installations = {
      "canonical" = {
        installation_id       = "123"
        selected_repositories = ["example-one"]
      }
      "aliased" = {
        installation_id       = "0123"
        selected_repositories = ["example-two"]
      }
    }
  }

  expect_failures = [var.installations]
}

run "non_numeric_installation_id" {
  command = plan

  variables {
    installations = {
      "one" = {
        installation_id       = "abc123"
        selected_repositories = ["example-one"]
      }
    }
  }

  expect_failures = [var.installations]
}

run "blank_installation_id" {
  command = plan

  variables {
    installations = {
      "one" = {
        installation_id       = ""
        selected_repositories = ["example-one"]
      }
    }
  }

  expect_failures = [var.installations]
}

run "empty_selected_repositories" {
  command = plan

  variables {
    installations = {
      "one" = {
        installation_id       = "100001"
        selected_repositories = []
      }
    }
  }

  expect_failures = [var.installations]
}

run "invalid_repository_name" {
  command = plan

  variables {
    installations = {
      "one" = {
        installation_id       = "100001"
        selected_repositories = ["bad/repo"]
      }
    }
  }

  expect_failures = [var.installations]
}

run "case_insensitive_duplicate_repositories" {
  command = plan

  variables {
    installations = {
      "one" = {
        installation_id       = "100001"
        selected_repositories = ["Example-Repo", "example-repo"]
      }
    }
  }

  expect_failures = [var.installations]
}

run "renamed_repository_lookup" {
  command = plan

  override_data {
    target = data.github_repository.selected["old-name"]
    values = {
      full_name = "example-org/new-name"
    }
  }

  variables {
    installations = {
      "one" = {
        installation_id       = "100001"
        selected_repositories = ["old-name"]
      }
    }
  }

  expect_failures = [github_app_installation_repositories.installation]
}
