mock_provider "github" {
  mock_resource "github_actions_runner_group" {
    defaults = {
      id = "42"
    }
  }

  mock_resource "github_actions_hosted_runner" {
    defaults = {
      id = "7"
    }
  }
}

run "runner_groups" {
  command = plan

  variables {
    runner_groups = {
      "ci" = {
        name                    = "ci"
        visibility              = "selected"
        selected_repository_ids = [123456789]
      }
      "release" = {
        name       = "release"
        visibility = "all"
      }
    }

    hosted_runners = {
      "ci-runner" = {
        name             = "ci-runner"
        size             = "4-core"
        runner_group_key = "ci"
        maximum_runners  = 5
        image = {
          id = "2306"
        }
      }
      "release-runner" = {
        name            = "release-runner"
        size            = "8-core"
        runner_group_id = 1
        image = {
          id = "2306"
        }
      }
    }
  }

  assert {
    condition     = length(github_actions_runner_group.group) == 2
    error_message = "two runner groups expected"
  }

  assert {
    condition     = length(github_actions_hosted_runner.runner) == 2
    error_message = "two hosted runners expected"
  }

  assert {
    condition     = output.runner_group_names["ci"] == "ci"
    error_message = "runner group names keyed by input key"
  }
}

run "runner_group_back_reference" {
  command = apply

  variables {
    runner_groups = {
      "ci" = {
        name                    = "ci"
        visibility              = "selected"
        selected_repository_ids = [123456789]
      }
    }

    hosted_runners = {
      "ci-runner" = {
        name             = "ci-runner"
        size             = "4-core"
        runner_group_key = "ci"
        image = {
          id = "2306"
        }
      }
      "release-runner" = {
        name            = "release-runner"
        size            = "8-core"
        runner_group_id = 1
        image = {
          id = "2306"
        }
      }
    }
  }

  assert {
    condition     = output.hosted_runner_runner_group_ids["ci-runner"] == 42
    error_message = "runner_group_key resolves to the group's numeric ID"
  }

  assert {
    condition     = output.hosted_runner_runner_group_ids["release-runner"] == 1
    error_message = "literal runner_group_id is carried through"
  }
}

run "unknown_runner_group_key" {
  command = plan

  variables {
    hosted_runners = {
      "ci-runner" = {
        name             = "ci-runner"
        size             = "4-core"
        runner_group_key = "missing"
        image = {
          id = "2306"
        }
      }
    }
  }

  expect_failures = [var.hosted_runners]
}

run "missing_runner_group" {
  command = plan

  variables {
    hosted_runners = {
      "ci-runner" = {
        name = "ci-runner"
        size = "4-core"
        image = {
          id = "2306"
        }
      }
    }
  }

  expect_failures = [var.hosted_runners]
}
