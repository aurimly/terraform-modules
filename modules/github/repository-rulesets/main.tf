terraform {
  required_providers {
    github = {
      source  = "integrations/github"
      version = ">= 6.10.0"
    }
  }
}

resource "github_repository_ruleset" "repository_ruleset" {
  for_each = var.repository_rulesets

  name        = each.value.name
  target      = each.value.target
  repository  = each.value.repository
  enforcement = each.value.enforcement

  dynamic "bypass_actors" {
    for_each = each.value.bypass_actors

    content {
      actor_id    = bypass_actors.value.actor_id
      actor_type  = bypass_actors.value.actor_type
      bypass_mode = bypass_actors.value.bypass_mode
    }
  }

  dynamic "conditions" {
    for_each = each.value.conditions != null ? [each.value.conditions] : []

    content {
      ref_name {
        include = conditions.value.ref_name.include
        exclude = conditions.value.ref_name.exclude
      }
    }
  }

  rules {
    creation                      = each.value.rules.creation
    update                        = each.value.rules.update
    update_allows_fetch_and_merge = each.value.rules.update_allows_fetch_and_merge
    deletion                      = each.value.rules.deletion
    non_fast_forward              = each.value.rules.non_fast_forward
    required_linear_history       = each.value.rules.required_linear_history
    required_signatures           = each.value.rules.required_signatures

    dynamic "pull_request" {
      for_each = each.value.rules.pull_request != null ? [each.value.rules.pull_request] : []

      content {
        allowed_merge_methods             = pull_request.value.allowed_merge_methods
        dismiss_stale_reviews_on_push     = pull_request.value.dismiss_stale_reviews_on_push
        require_code_owner_review         = pull_request.value.require_code_owner_review
        require_last_push_approval        = pull_request.value.require_last_push_approval
        required_approving_review_count   = pull_request.value.required_approving_review_count
        required_review_thread_resolution = pull_request.value.required_review_thread_resolution

        dynamic "required_reviewers" {
          for_each = pull_request.value.required_reviewers

          content {
            file_patterns     = required_reviewers.value.file_patterns
            minimum_approvals = required_reviewers.value.minimum_approvals

            reviewer {
              id   = required_reviewers.value.team_id
              type = "Team"
            }
          }
        }
      }
    }

    dynamic "required_status_checks" {
      for_each = each.value.rules.required_status_checks != null ? [each.value.rules.required_status_checks] : []

      content {
        strict_required_status_checks_policy = required_status_checks.value.strict_required_status_checks_policy
        do_not_enforce_on_create             = required_status_checks.value.do_not_enforce_on_create

        dynamic "required_check" {
          for_each = required_status_checks.value.required_checks

          content {
            context        = required_check.value.context
            integration_id = required_check.value.integration_id
          }
        }
      }
    }

    dynamic "merge_queue" {
      for_each = each.value.rules.merge_queue != null ? [each.value.rules.merge_queue] : []

      content {
        check_response_timeout_minutes    = merge_queue.value.check_response_timeout_minutes
        grouping_strategy                 = merge_queue.value.grouping_strategy
        max_entries_to_build              = merge_queue.value.max_entries_to_build
        max_entries_to_merge              = merge_queue.value.max_entries_to_merge
        merge_method                      = merge_queue.value.merge_method
        min_entries_to_merge              = merge_queue.value.min_entries_to_merge
        min_entries_to_merge_wait_minutes = merge_queue.value.min_entries_to_merge_wait_minutes
      }
    }

    dynamic "commit_message_pattern" {
      for_each = each.value.rules.commit_message_pattern != null ? [each.value.rules.commit_message_pattern] : []

      content {
        name     = commit_message_pattern.value.name
        negate   = commit_message_pattern.value.negate
        operator = commit_message_pattern.value.operator
        pattern  = commit_message_pattern.value.pattern
      }
    }

    dynamic "commit_author_email_pattern" {
      for_each = each.value.rules.commit_author_email_pattern != null ? [each.value.rules.commit_author_email_pattern] : []

      content {
        name     = commit_author_email_pattern.value.name
        negate   = commit_author_email_pattern.value.negate
        operator = commit_author_email_pattern.value.operator
        pattern  = commit_author_email_pattern.value.pattern
      }
    }

    dynamic "committer_email_pattern" {
      for_each = each.value.rules.committer_email_pattern != null ? [each.value.rules.committer_email_pattern] : []

      content {
        name     = committer_email_pattern.value.name
        negate   = committer_email_pattern.value.negate
        operator = committer_email_pattern.value.operator
        pattern  = committer_email_pattern.value.pattern
      }
    }

    dynamic "branch_name_pattern" {
      for_each = each.value.rules.branch_name_pattern != null ? [each.value.rules.branch_name_pattern] : []

      content {
        name     = branch_name_pattern.value.name
        negate   = branch_name_pattern.value.negate
        operator = branch_name_pattern.value.operator
        pattern  = branch_name_pattern.value.pattern
      }
    }

    dynamic "tag_name_pattern" {
      for_each = each.value.rules.tag_name_pattern != null ? [each.value.rules.tag_name_pattern] : []

      content {
        name     = tag_name_pattern.value.name
        negate   = tag_name_pattern.value.negate
        operator = tag_name_pattern.value.operator
        pattern  = tag_name_pattern.value.pattern
      }
    }

    dynamic "required_code_scanning" {
      for_each = each.value.rules.required_code_scanning != null ? [each.value.rules.required_code_scanning] : []

      content {
        dynamic "required_code_scanning_tool" {
          for_each = required_code_scanning.value

          content {
            alerts_threshold          = required_code_scanning_tool.value.alerts_threshold
            security_alerts_threshold = required_code_scanning_tool.value.security_alerts_threshold
            tool                      = required_code_scanning_tool.value.tool
          }
        }
      }
    }

    dynamic "copilot_code_review" {
      for_each = each.value.rules.copilot_code_review != null ? [each.value.rules.copilot_code_review] : []

      content {
        review_on_push             = copilot_code_review.value.review_on_push
        review_draft_pull_requests = copilot_code_review.value.review_draft_pull_requests
      }
    }

    dynamic "required_deployments" {
      for_each = each.value.rules.required_deployments != null ? [each.value.rules.required_deployments] : []

      content {
        required_deployment_environments = required_deployments.value
      }
    }

    dynamic "file_path_restriction" {
      for_each = each.value.rules.file_path_restriction != null ? [each.value.rules.file_path_restriction] : []

      content {
        restricted_file_paths = file_path_restriction.value
      }
    }

    dynamic "max_file_size" {
      for_each = each.value.rules.max_file_size != null ? [each.value.rules.max_file_size] : []

      content {
        max_file_size = max_file_size.value
      }
    }

    dynamic "max_file_path_length" {
      for_each = each.value.rules.max_file_path_length != null ? [each.value.rules.max_file_path_length] : []

      content {
        max_file_path_length = max_file_path_length.value
      }
    }

    dynamic "file_extension_restriction" {
      for_each = each.value.rules.file_extension_restriction != null ? [each.value.rules.file_extension_restriction] : []

      content {
        restricted_file_extensions = file_extension_restriction.value
      }
    }
  }
}

resource "github_organization_ruleset" "organization_ruleset" {
  for_each = var.organization_rulesets

  name        = each.value.name
  target      = each.value.target
  enforcement = each.value.enforcement

  dynamic "bypass_actors" {
    for_each = each.value.bypass_actors

    content {
      actor_id    = bypass_actors.value.actor_id
      actor_type  = bypass_actors.value.actor_type
      bypass_mode = bypass_actors.value.bypass_mode
    }
  }

  dynamic "conditions" {
    for_each = [each.value.conditions]

    content {
      dynamic "ref_name" {
        for_each = conditions.value.ref_name != null ? [conditions.value.ref_name] : []

        content {
          include = ref_name.value.include
          exclude = ref_name.value.exclude
        }
      }

      dynamic "repository_name" {
        for_each = conditions.value.repository_name != null ? [conditions.value.repository_name] : []

        content {
          include   = repository_name.value.include
          exclude   = repository_name.value.exclude
          protected = repository_name.value.protected
        }
      }

      repository_id = conditions.value.repository_id

      dynamic "repository_property" {
        for_each = conditions.value.repository_property != null ? [conditions.value.repository_property] : []

        content {
          include = length(repository_property.value.include) > 0 ? [
            for property in repository_property.value.include : {
              name            = property.name
              property_values = property.property_values
              source          = property.source
            }
          ] : null
          exclude = length(repository_property.value.exclude) > 0 ? [
            for property in repository_property.value.exclude : {
              name            = property.name
              property_values = property.property_values
              source          = property.source
            }
          ] : null
        }
      }
    }
  }

  rules {
    creation                = each.value.rules.creation
    update                  = each.value.rules.update
    deletion                = each.value.rules.deletion
    non_fast_forward        = each.value.rules.non_fast_forward
    required_linear_history = each.value.rules.required_linear_history
    required_signatures     = each.value.rules.required_signatures

    dynamic "pull_request" {
      for_each = each.value.rules.pull_request != null ? [each.value.rules.pull_request] : []

      content {
        allowed_merge_methods             = pull_request.value.allowed_merge_methods
        dismiss_stale_reviews_on_push     = pull_request.value.dismiss_stale_reviews_on_push
        require_code_owner_review         = pull_request.value.require_code_owner_review
        require_last_push_approval        = pull_request.value.require_last_push_approval
        required_approving_review_count   = pull_request.value.required_approving_review_count
        required_review_thread_resolution = pull_request.value.required_review_thread_resolution

        dynamic "required_reviewers" {
          for_each = pull_request.value.required_reviewers

          content {
            file_patterns     = required_reviewers.value.file_patterns
            minimum_approvals = required_reviewers.value.minimum_approvals

            reviewer {
              id   = required_reviewers.value.team_id
              type = "Team"
            }
          }
        }
      }
    }

    dynamic "required_status_checks" {
      for_each = each.value.rules.required_status_checks != null ? [each.value.rules.required_status_checks] : []

      content {
        strict_required_status_checks_policy = required_status_checks.value.strict_required_status_checks_policy
        do_not_enforce_on_create             = required_status_checks.value.do_not_enforce_on_create

        dynamic "required_check" {
          for_each = required_status_checks.value.required_checks

          content {
            context        = required_check.value.context
            integration_id = required_check.value.integration_id
          }
        }
      }
    }

    dynamic "required_workflows" {
      for_each = each.value.rules.required_workflows != null ? [each.value.rules.required_workflows] : []

      content {
        do_not_enforce_on_create = required_workflows.value.do_not_enforce_on_create

        dynamic "required_workflow" {
          for_each = required_workflows.value.workflows

          content {
            repository_id = required_workflow.value.repository_id
            path          = required_workflow.value.path
            ref           = required_workflow.value.ref
          }
        }
      }
    }

    dynamic "commit_message_pattern" {
      for_each = each.value.rules.commit_message_pattern != null ? [each.value.rules.commit_message_pattern] : []

      content {
        name     = commit_message_pattern.value.name
        negate   = commit_message_pattern.value.negate
        operator = commit_message_pattern.value.operator
        pattern  = commit_message_pattern.value.pattern
      }
    }

    dynamic "commit_author_email_pattern" {
      for_each = each.value.rules.commit_author_email_pattern != null ? [each.value.rules.commit_author_email_pattern] : []

      content {
        name     = commit_author_email_pattern.value.name
        negate   = commit_author_email_pattern.value.negate
        operator = commit_author_email_pattern.value.operator
        pattern  = commit_author_email_pattern.value.pattern
      }
    }

    dynamic "committer_email_pattern" {
      for_each = each.value.rules.committer_email_pattern != null ? [each.value.rules.committer_email_pattern] : []

      content {
        name     = committer_email_pattern.value.name
        negate   = committer_email_pattern.value.negate
        operator = committer_email_pattern.value.operator
        pattern  = committer_email_pattern.value.pattern
      }
    }

    dynamic "branch_name_pattern" {
      for_each = each.value.rules.branch_name_pattern != null ? [each.value.rules.branch_name_pattern] : []

      content {
        name     = branch_name_pattern.value.name
        negate   = branch_name_pattern.value.negate
        operator = branch_name_pattern.value.operator
        pattern  = branch_name_pattern.value.pattern
      }
    }

    dynamic "tag_name_pattern" {
      for_each = each.value.rules.tag_name_pattern != null ? [each.value.rules.tag_name_pattern] : []

      content {
        name     = tag_name_pattern.value.name
        negate   = tag_name_pattern.value.negate
        operator = tag_name_pattern.value.operator
        pattern  = tag_name_pattern.value.pattern
      }
    }

    dynamic "required_code_scanning" {
      for_each = each.value.rules.required_code_scanning != null ? [each.value.rules.required_code_scanning] : []

      content {
        dynamic "required_code_scanning_tool" {
          for_each = required_code_scanning.value

          content {
            alerts_threshold          = required_code_scanning_tool.value.alerts_threshold
            security_alerts_threshold = required_code_scanning_tool.value.security_alerts_threshold
            tool                      = required_code_scanning_tool.value.tool
          }
        }
      }
    }

    dynamic "copilot_code_review" {
      for_each = each.value.rules.copilot_code_review != null ? [each.value.rules.copilot_code_review] : []

      content {
        review_on_push             = copilot_code_review.value.review_on_push
        review_draft_pull_requests = copilot_code_review.value.review_draft_pull_requests
      }
    }

    dynamic "file_path_restriction" {
      for_each = each.value.rules.file_path_restriction != null ? [each.value.rules.file_path_restriction] : []

      content {
        restricted_file_paths = file_path_restriction.value
      }
    }

    dynamic "max_file_size" {
      for_each = each.value.rules.max_file_size != null ? [each.value.rules.max_file_size] : []

      content {
        max_file_size = max_file_size.value
      }
    }

    dynamic "max_file_path_length" {
      for_each = each.value.rules.max_file_path_length != null ? [each.value.rules.max_file_path_length] : []

      content {
        max_file_path_length = max_file_path_length.value
      }
    }

    dynamic "file_extension_restriction" {
      for_each = each.value.rules.file_extension_restriction != null ? [each.value.rules.file_extension_restriction] : []

      content {
        restricted_file_extensions = file_extension_restriction.value
      }
    }
  }
}
