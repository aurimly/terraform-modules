mock_provider "github" {
  mock_resource "github_repository_ruleset" {
    defaults = {
      id         = "example-repo:1"
      ruleset_id = 1
      node_id    = "RRS_node_1"
      etag       = "etag"
    }
  }

  mock_resource "github_organization_ruleset" {
    defaults = {
      id         = "1"
      ruleset_id = 1
      node_id    = "ORS_node_1"
      etag       = "etag"
    }
  }
}

run "rulesets" {
  command = plan

  variables {
    repository_rulesets = {
      "main" = {
        repository  = "example-repo"
        name        = "main"
        target      = "branch"
        enforcement = "active"

        bypass_actors = [
          {
            actor_id    = 12345
            actor_type  = "Team"
            bypass_mode = "pull_request"
          }
        ]

        conditions = {
          ref_name = {
            include = ["~DEFAULT_BRANCH"]
          }
        }

        rules = {
          required_linear_history = true

          pull_request = {
            allowed_merge_methods           = ["squash"]
            required_approving_review_count = 1
            required_reviewers = [
              {
                team_id           = 12345
                file_patterns     = ["**/*"]
                minimum_approvals = 1
              }
            ]
          }

          required_status_checks = {
            required_checks = [
              { context = "ci" },
              { context = "lint", integration_id = 99 }
            ]
          }

          required_code_scanning = [
            {
              tool                      = "CodeQL"
              alerts_threshold          = "errors"
              security_alerts_threshold = "high_or_higher"
            }
          ]
        }
      }

      "push" = {
        repository  = "example-repo"
        name        = "push"
        target      = "push"
        enforcement = "active"

        rules = {
          file_path_restriction      = [".github/workflows/*"]
          max_file_size              = 10
          max_file_path_length       = 255
          file_extension_restriction = ["*.exe"]
        }
      }
    }

    organization_rulesets = {
      "org-main" = {
        name        = "org-main"
        target      = "branch"
        enforcement = "active"

        conditions = {
          ref_name = {
            include = ["~ALL"]
          }
          repository_name = {
            include = ["example-*"]
          }
        }

        rules = {
          pull_request = {
            allowed_merge_methods = ["merge"]
          }

          required_workflows = {
            workflows = [
              {
                repository_id = 123456789
                path          = ".github/workflows/ci.yml"
                ref           = "main"
              }
            ]
          }
        }
      }

      "org-push" = {
        name        = "org-push"
        target      = "push"
        enforcement = "active"

        conditions = {
          repository_property = {
            include = [
              {
                name            = "environment"
                property_values = ["production"]
              }
            ]
          }
        }

        rules = {
          max_file_size = 10
        }
      }
    }
  }

  assert {
    condition     = length(github_repository_ruleset.repository_ruleset) == 2
    error_message = "two repository rulesets expected"
  }

  assert {
    condition     = length(github_organization_ruleset.organization_ruleset) == 2
    error_message = "two organization rulesets expected"
  }

  assert {
    condition     = length(github_repository_ruleset.repository_ruleset["main"].rules[0].pull_request) == 1
    error_message = "branch ruleset carries the pull_request block"
  }

  assert {
    condition     = length(github_repository_ruleset.repository_ruleset["push"].rules[0].pull_request) == 0
    error_message = "push ruleset does not carry pull_request"
  }

  assert {
    condition     = length(github_repository_ruleset.repository_ruleset["push"].rules[0].file_path_restriction) == 1
    error_message = "push ruleset carries the file_path_restriction block"
  }

  assert {
    condition     = length(github_organization_ruleset.organization_ruleset["org-main"].rules[0].pull_request) == 1
    error_message = "organization branch ruleset carries the pull_request block"
  }

  assert {
    condition     = github_organization_ruleset.organization_ruleset["org-push"].conditions[0].repository_property[0].include[0].source == "custom"
    error_message = "repository property source defaults to custom"
  }

  assert {
    condition     = output.repository_ruleset_names["main"] == "main"
    error_message = "repository ruleset names keyed by input key"
  }
}

run "push_with_branch_rule" {
  command = plan

  variables {
    repository_rulesets = {
      "push" = {
        repository  = "example-repo"
        name        = "push"
        target      = "push"
        enforcement = "active"

        rules = {
          creation      = true
          max_file_size = 10
        }
      }
    }
  }

  expect_failures = [var.repository_rulesets]
}

run "branch_without_conditions" {
  command = plan

  variables {
    repository_rulesets = {
      "main" = {
        repository  = "example-repo"
        name        = "main"
        target      = "branch"
        enforcement = "active"

        rules = {
          required_linear_history = true
        }
      }
    }
  }

  expect_failures = [var.repository_rulesets]
}

run "org_with_two_selectors" {
  command = plan

  variables {
    organization_rulesets = {
      "org-main" = {
        name        = "org-main"
        target      = "branch"
        enforcement = "active"

        conditions = {
          ref_name = {
            include = ["~ALL"]
          }
          repository_name = {
            include = ["example-*"]
          }
          repository_id = [123456789]
        }

        rules = {
          required_linear_history = true
        }
      }
    }
  }

  expect_failures = [var.organization_rulesets]
}

run "org_empty_repository_property" {
  command = plan

  variables {
    organization_rulesets = {
      "org-push" = {
        name        = "org-push"
        target      = "push"
        enforcement = "active"

        conditions = {
          repository_property = {}
        }

        rules = {
          max_file_size = 10
        }
      }
    }
  }

  expect_failures = [var.organization_rulesets]
}

run "update_without_update_rule" {
  command = plan

  variables {
    repository_rulesets = {
      "main" = {
        repository  = "example-repo"
        name        = "main"
        target      = "branch"
        enforcement = "active"

        conditions = {
          ref_name = {
            include = ["~ALL"]
          }
        }

        rules = {
          update_allows_fetch_and_merge = true
        }
      }
    }
  }

  expect_failures = [var.repository_rulesets]
}
