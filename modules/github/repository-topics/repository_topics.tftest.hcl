mock_provider "github" {
  mock_resource "github_repository_topics" {
    defaults = {
      id = "example-repo"
    }
  }
}

run "repository_topics" {
  command = plan

  variables {
    repository_topics = {
      "example-repo" = {
        topics = ["terraform", "infra"]
      }
      "example-service" = {
        topics = ["service", "go"]
      }
    }
  }

  assert {
    condition     = length(github_repository_topics.topics) == 2
    error_message = "two repository topic resources expected"
  }

  assert {
    condition     = length(output.topics["example-repo"]) == 2 && contains(output.topics["example-repo"], "infra") && contains(output.topics["example-repo"], "terraform")
    error_message = "topics are keyed by repository and sorted"
  }

  assert {
    condition     = output.repository_names["example-service"] == "example-service"
    error_message = "repository names keyed by map key"
  }
}

run "invalid_topic" {
  command = plan

  variables {
    repository_topics = {
      "example-repo" = {
        topics = ["Infra"]
      }
    }
  }

  expect_failures = [var.repository_topics]
}
