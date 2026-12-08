variable "repository_rulesets" {
  description = "Map of repository rulesets keyed by an arbitrary stable identifier. Each entry carries its repository name. The key is not sent to GitHub."
  type = map(object({
    repository  = string
    name        = string
    target      = string
    enforcement = string
    bypass_actors = optional(list(object({
      actor_id    = optional(number)
      actor_type  = string
      bypass_mode = string
    })), [])
    conditions = optional(object({
      ref_name = object({
        include = list(string)
        exclude = optional(list(string), [])
      })
    }))
    rules = object({
      creation                      = optional(bool)
      update                        = optional(bool)
      update_allows_fetch_and_merge = optional(bool)
      deletion                      = optional(bool)
      non_fast_forward              = optional(bool)
      required_linear_history       = optional(bool)
      required_signatures           = optional(bool)

      pull_request = optional(object({
        allowed_merge_methods             = optional(list(string))
        dismiss_stale_reviews_on_push     = optional(bool)
        require_code_owner_review         = optional(bool)
        require_last_push_approval        = optional(bool)
        required_approving_review_count   = optional(number)
        required_review_thread_resolution = optional(bool)
        required_reviewers = optional(list(object({
          team_id           = number
          file_patterns     = list(string)
          minimum_approvals = number
        })), [])
      }))

      required_status_checks = optional(object({
        strict_required_status_checks_policy = optional(bool)
        do_not_enforce_on_create             = optional(bool)
        required_checks = list(object({
          context        = string
          integration_id = optional(number)
        }))
      }))

      required_deployments = optional(list(string))

      merge_queue = optional(object({
        check_response_timeout_minutes    = optional(number)
        grouping_strategy                 = optional(string)
        max_entries_to_build              = optional(number)
        max_entries_to_merge              = optional(number)
        merge_method                      = optional(string)
        min_entries_to_merge              = optional(number)
        min_entries_to_merge_wait_minutes = optional(number)
      }))

      commit_message_pattern = optional(object({
        name     = optional(string)
        negate   = optional(bool)
        operator = string
        pattern  = string
      }))

      commit_author_email_pattern = optional(object({
        name     = optional(string)
        negate   = optional(bool)
        operator = string
        pattern  = string
      }))

      committer_email_pattern = optional(object({
        name     = optional(string)
        negate   = optional(bool)
        operator = string
        pattern  = string
      }))

      branch_name_pattern = optional(object({
        name     = optional(string)
        negate   = optional(bool)
        operator = string
        pattern  = string
      }))

      tag_name_pattern = optional(object({
        name     = optional(string)
        negate   = optional(bool)
        operator = string
        pattern  = string
      }))

      required_code_scanning = optional(list(object({
        tool                      = string
        alerts_threshold          = string
        security_alerts_threshold = string
      })))

      copilot_code_review = optional(object({
        review_on_push             = optional(bool)
        review_draft_pull_requests = optional(bool)
      }))

      file_path_restriction      = optional(list(string))
      max_file_size              = optional(number)
      max_file_path_length       = optional(number)
      file_extension_restriction = optional(list(string))
    })
  }))
  default = {}

  validation {
    condition = alltrue([
      for entry in values(var.repository_rulesets) :
      contains(["branch", "tag", "push"], entry.target) &&
      contains(["disabled", "active", "evaluate"], entry.enforcement) &&
      length(entry.name) >= 1 && length(entry.name) <= 100 &&
      can(regex("^[-a-zA-Z0-9_.]{1,100}$", entry.repository))
    ])
    error_message = "target must be branch, tag or push; enforcement must be disabled, active or evaluate; repository must be a valid GitHub repository name."
  }

  validation {
    condition = alltrue([
      for entry in values(var.repository_rulesets) : alltrue([
        for rule_name, rule_value in entry.rules :
        rule_value == null || rule_value == false || (
          entry.target == "push" ? contains(
            ["file_path_restriction", "max_file_size", "max_file_path_length", "file_extension_restriction"], rule_name
            ) : contains(
            ["creation", "update", "update_allows_fetch_and_merge", "deletion", "non_fast_forward", "required_linear_history", "required_signatures", "pull_request", "required_status_checks", "required_deployments", "merge_queue", "commit_message_pattern", "commit_author_email_pattern", "committer_email_pattern", "branch_name_pattern", "tag_name_pattern", "required_code_scanning", "copilot_code_review"],
            rule_name
          )
        )
      ])
    ])
    error_message = "Push rulesets support only file_path_restriction, max_file_size, max_file_path_length and file_extension_restriction; branch/tag rulesets support the other rules."
  }

  validation {
    condition = alltrue([
      for entry in values(var.repository_rulesets) :
      entry.target == "push" ? entry.conditions == null : entry.conditions != null
    ])
    error_message = "Branch and tag rulesets require conditions; push rulesets must not set them."
  }

  validation {
    condition = alltrue([
      for entry in values(var.repository_rulesets) :
      (entry.rules.update_allows_fetch_and_merge != true || entry.rules.update == true) &&
      !(entry.rules.branch_name_pattern != null && entry.rules.tag_name_pattern != null)
    ])
    error_message = "update_allows_fetch_and_merge requires update = true, and branch_name_pattern and tag_name_pattern cannot both be set."
  }

  validation {
    condition = alltrue([
      for entry in values(var.repository_rulesets) : alltrue([
        for actor in entry.bypass_actors :
        contains(["RepositoryRole", "Team", "Integration", "OrganizationAdmin", "DeployKey", "EnterpriseOwner", "User"], actor.actor_type) &&
        contains(["always", "pull_request", "exempt"], actor.bypass_mode) &&
        (contains(["OrganizationAdmin", "EnterpriseOwner", "DeployKey"], actor.actor_type) ? actor.actor_id == null : actor.actor_id != null)
      ])
    ])
    error_message = "bypass_actors need a valid actor_type and bypass_mode; actor_id is required for Team, Integration, RepositoryRole and User and must be null for OrganizationAdmin, EnterpriseOwner and DeployKey."
  }

  validation {
    condition = alltrue([
      for entry in values(var.repository_rulesets) : alltrue([
        for pattern in [
          entry.rules.branch_name_pattern,
          entry.rules.tag_name_pattern,
          entry.rules.commit_message_pattern,
          entry.rules.commit_author_email_pattern,
          entry.rules.committer_email_pattern,
        ] :
        pattern == null ? true : contains(["starts_with", "ends_with", "contains", "regex"], pattern.operator)
      ])
    ])
    error_message = "Pattern operators must be starts_with, ends_with, contains or regex."
  }

  validation {
    condition = alltrue([
      for entry in values(var.repository_rulesets) :
      entry.rules.pull_request == null ? true : (
        (entry.rules.pull_request.allowed_merge_methods == null ? true : (
          length(entry.rules.pull_request.allowed_merge_methods) >= 1 &&
          alltrue([for method in entry.rules.pull_request.allowed_merge_methods : contains(["merge", "squash", "rebase"], method)])
        )) &&
        (entry.rules.pull_request.required_approving_review_count == null ? true : (
          entry.rules.pull_request.required_approving_review_count >= 0 &&
          entry.rules.pull_request.required_approving_review_count <= 10
        )) &&
        alltrue([for reviewer in entry.rules.pull_request.required_reviewers : length(reviewer.file_patterns) >= 1 && reviewer.minimum_approvals >= 0])
      )
    ])
    error_message = "Pull request settings need at least one allowed merge method, 0-10 approving reviews, and reviewers with file patterns and a non-negative minimum."
  }

  validation {
    condition = alltrue([
      for entry in values(var.repository_rulesets) :
      entry.rules.required_status_checks == null ? true : length(entry.rules.required_status_checks.required_checks) >= 1
    ])
    error_message = "required_status_checks needs at least one required_check."
  }

  validation {
    condition = alltrue([
      for entry in values(var.repository_rulesets) :
      entry.rules.merge_queue == null ? true : (
        (entry.rules.merge_queue.grouping_strategy == null ? true : contains(["ALLGREEN", "HEADGREEN"], entry.rules.merge_queue.grouping_strategy)) &&
        (entry.rules.merge_queue.merge_method == null ? true : contains(["MERGE", "SQUASH", "REBASE"], entry.rules.merge_queue.merge_method)) &&
        (entry.rules.merge_queue.check_response_timeout_minutes == null ? true : (entry.rules.merge_queue.check_response_timeout_minutes >= 0 && entry.rules.merge_queue.check_response_timeout_minutes <= 360)) &&
        (entry.rules.merge_queue.max_entries_to_build == null ? true : (entry.rules.merge_queue.max_entries_to_build >= 0 && entry.rules.merge_queue.max_entries_to_build <= 100)) &&
        (entry.rules.merge_queue.max_entries_to_merge == null ? true : (entry.rules.merge_queue.max_entries_to_merge >= 0 && entry.rules.merge_queue.max_entries_to_merge <= 100)) &&
        (entry.rules.merge_queue.min_entries_to_merge == null ? true : (entry.rules.merge_queue.min_entries_to_merge >= 0 && entry.rules.merge_queue.min_entries_to_merge <= 100)) &&
        (entry.rules.merge_queue.min_entries_to_merge_wait_minutes == null ? true : (entry.rules.merge_queue.min_entries_to_merge_wait_minutes >= 0 && entry.rules.merge_queue.min_entries_to_merge_wait_minutes <= 360))
      )
    ])
    error_message = "merge_queue settings must use valid enums and numeric ranges."
  }

  validation {
    condition = alltrue([
      for entry in values(var.repository_rulesets) :
      entry.rules.required_code_scanning == null ? true : (
        length(entry.rules.required_code_scanning) >= 1 &&
        alltrue([
          for tool in entry.rules.required_code_scanning :
          contains(["none", "errors", "errors_and_warnings", "all"], tool.alerts_threshold) &&
          contains(["none", "critical", "high_or_higher", "medium_or_higher", "all"], tool.security_alerts_threshold)
        ])
      )
    ])
    error_message = "required_code_scanning needs at least one tool with valid alert thresholds."
  }

  validation {
    condition = alltrue([
      for entry in values(var.repository_rulesets) :
      (entry.rules.required_deployments == null ? true : length(entry.rules.required_deployments) >= 1) &&
      (entry.rules.file_path_restriction == null ? true : length(entry.rules.file_path_restriction) >= 1) &&
      (entry.rules.file_extension_restriction == null ? true : length(entry.rules.file_extension_restriction) >= 1) &&
      (entry.rules.max_file_size == null ? true : (entry.rules.max_file_size >= 1 && entry.rules.max_file_size <= 100)) &&
      (entry.rules.max_file_path_length == null ? true : (entry.rules.max_file_path_length >= 1 && entry.rules.max_file_path_length <= 32767))
    ])
    error_message = "Restriction lists need at least one entry; max_file_size is 1-100 and max_file_path_length is 1-32767."
  }
}

variable "organization_rulesets" {
  description = "Map of organization rulesets keyed by an arbitrary stable identifier. The key is not sent to GitHub."
  type = map(object({
    name        = string
    target      = string
    enforcement = string
    bypass_actors = optional(list(object({
      actor_id    = optional(number)
      actor_type  = string
      bypass_mode = string
    })), [])
    conditions = object({
      ref_name = optional(object({
        include = list(string)
        exclude = optional(list(string), [])
      }))
      repository_name = optional(object({
        include   = list(string)
        exclude   = optional(list(string), [])
        protected = optional(bool)
      }))
      repository_id = optional(list(number))
      repository_property = optional(object({
        include = optional(list(object({
          name            = string
          property_values = list(string)
          source          = optional(string, "custom")
        })), [])
        exclude = optional(list(object({
          name            = string
          property_values = list(string)
          source          = optional(string, "custom")
        })), [])
      }))
    })
    rules = object({
      creation                = optional(bool)
      update                  = optional(bool)
      deletion                = optional(bool)
      non_fast_forward        = optional(bool)
      required_linear_history = optional(bool)
      required_signatures     = optional(bool)

      pull_request = optional(object({
        allowed_merge_methods             = optional(list(string))
        dismiss_stale_reviews_on_push     = optional(bool)
        require_code_owner_review         = optional(bool)
        require_last_push_approval        = optional(bool)
        required_approving_review_count   = optional(number)
        required_review_thread_resolution = optional(bool)
        required_reviewers = optional(list(object({
          team_id           = number
          file_patterns     = list(string)
          minimum_approvals = number
        })), [])
      }))

      required_status_checks = optional(object({
        strict_required_status_checks_policy = optional(bool)
        do_not_enforce_on_create             = optional(bool)
        required_checks = list(object({
          context        = string
          integration_id = optional(number)
        }))
      }))

      required_workflows = optional(object({
        do_not_enforce_on_create = optional(bool)
        workflows = list(object({
          repository_id = number
          path          = string
          ref           = optional(string)
        }))
      }))

      commit_message_pattern = optional(object({
        name     = optional(string)
        negate   = optional(bool)
        operator = string
        pattern  = string
      }))

      commit_author_email_pattern = optional(object({
        name     = optional(string)
        negate   = optional(bool)
        operator = string
        pattern  = string
      }))

      committer_email_pattern = optional(object({
        name     = optional(string)
        negate   = optional(bool)
        operator = string
        pattern  = string
      }))

      branch_name_pattern = optional(object({
        name     = optional(string)
        negate   = optional(bool)
        operator = string
        pattern  = string
      }))

      tag_name_pattern = optional(object({
        name     = optional(string)
        negate   = optional(bool)
        operator = string
        pattern  = string
      }))

      required_code_scanning = optional(list(object({
        tool                      = string
        alerts_threshold          = string
        security_alerts_threshold = string
      })))

      copilot_code_review = optional(object({
        review_on_push             = optional(bool)
        review_draft_pull_requests = optional(bool)
      }))

      file_path_restriction      = optional(list(string))
      max_file_size              = optional(number)
      max_file_path_length       = optional(number)
      file_extension_restriction = optional(list(string))
    })
  }))
  default = {}

  validation {
    condition = alltrue([
      for entry in values(var.organization_rulesets) :
      contains(["branch", "tag", "push"], entry.target) &&
      contains(["disabled", "active", "evaluate"], entry.enforcement) &&
      length(entry.name) >= 1 && length(entry.name) <= 100
    ])
    error_message = "target must be branch, tag or push; enforcement must be disabled, active or evaluate; name must be 1-100 characters."
  }

  validation {
    condition = alltrue([
      for entry in values(var.organization_rulesets) : alltrue([
        for rule_name, rule_value in entry.rules :
        rule_value == null || rule_value == false || (
          entry.target == "push" ? contains(
            ["file_path_restriction", "max_file_size", "max_file_path_length", "file_extension_restriction"], rule_name
            ) : contains(
            ["creation", "update", "deletion", "non_fast_forward", "required_linear_history", "required_signatures", "pull_request", "required_status_checks", "required_workflows", "commit_message_pattern", "commit_author_email_pattern", "committer_email_pattern", "branch_name_pattern", "tag_name_pattern", "required_code_scanning", "copilot_code_review"],
            rule_name
          )
        )
      ])
    ])
    error_message = "Push rulesets support only file_path_restriction, max_file_size, max_file_path_length and file_extension_restriction; branch/tag rulesets support the other rules."
  }

  validation {
    condition = alltrue([
      for entry in values(var.organization_rulesets) :
      (entry.target == "push" ? entry.conditions.ref_name == null : entry.conditions.ref_name != null) &&
      (
        (entry.conditions.repository_name != null ? 1 : 0) +
        (entry.conditions.repository_id != null ? 1 : 0) +
        (entry.conditions.repository_property != null ? 1 : 0)
      ) == 1
    ])
    error_message = "Branch and tag rulesets need ref_name; push rulesets must not set it. Set exactly one of repository_name, repository_id or repository_property."
  }

  validation {
    condition = alltrue([
      for entry in values(var.organization_rulesets) : alltrue([
        for actor in entry.bypass_actors :
        contains(["RepositoryRole", "Team", "Integration", "OrganizationAdmin", "DeployKey", "EnterpriseOwner"], actor.actor_type) &&
        contains(["always", "pull_request", "exempt"], actor.bypass_mode) &&
        (contains(["OrganizationAdmin", "EnterpriseOwner", "DeployKey"], actor.actor_type) ? actor.actor_id == null : actor.actor_id != null)
      ])
    ])
    error_message = "Organization bypass_actors cannot use User; actor_id is required for Team, Integration and RepositoryRole and must be null for OrganizationAdmin, EnterpriseOwner and DeployKey."
  }

  validation {
    condition = alltrue([
      for entry in values(var.organization_rulesets) : alltrue([
        for pattern in [
          entry.rules.branch_name_pattern,
          entry.rules.tag_name_pattern,
          entry.rules.commit_message_pattern,
          entry.rules.commit_author_email_pattern,
          entry.rules.committer_email_pattern,
        ] :
        pattern == null ? true : contains(["starts_with", "ends_with", "contains", "regex"], pattern.operator)
      ])
    ])
    error_message = "Pattern operators must be starts_with, ends_with, contains or regex."
  }

  validation {
    condition = alltrue([
      for entry in values(var.organization_rulesets) :
      entry.rules.pull_request == null ? true : (
        (entry.rules.pull_request.allowed_merge_methods == null ? true : (
          length(entry.rules.pull_request.allowed_merge_methods) >= 1 &&
          alltrue([for method in entry.rules.pull_request.allowed_merge_methods : contains(["merge", "squash", "rebase"], method)])
        )) &&
        (entry.rules.pull_request.required_approving_review_count == null ? true : (
          entry.rules.pull_request.required_approving_review_count >= 0 &&
          entry.rules.pull_request.required_approving_review_count <= 10
        )) &&
        alltrue([for reviewer in entry.rules.pull_request.required_reviewers : length(reviewer.file_patterns) >= 1 && reviewer.minimum_approvals >= 0])
      )
    ])
    error_message = "Pull request settings need at least one allowed merge method, 0-10 approving reviews, and reviewers with file patterns and a non-negative minimum."
  }

  validation {
    condition = alltrue([
      for entry in values(var.organization_rulesets) :
      entry.rules.required_status_checks == null ? true : length(entry.rules.required_status_checks.required_checks) >= 1
    ])
    error_message = "required_status_checks needs at least one required_check."
  }

  validation {
    condition = alltrue([
      for entry in values(var.organization_rulesets) :
      entry.rules.required_workflows == null ? true : (
        length(entry.rules.required_workflows.workflows) >= 1 &&
        alltrue([for workflow in entry.rules.required_workflows.workflows : can(regex("^[.]github/workflows/.*$", workflow.path))])
      )
    ])
    error_message = "required_workflows needs at least one workflow path under .github/workflows/."
  }

  validation {
    condition = alltrue([
      for entry in values(var.organization_rulesets) :
      entry.rules.required_code_scanning == null ? true : (
        length(entry.rules.required_code_scanning) >= 1 &&
        alltrue([
          for tool in entry.rules.required_code_scanning :
          contains(["none", "errors", "errors_and_warnings", "all"], tool.alerts_threshold) &&
          contains(["none", "critical", "high_or_higher", "medium_or_higher", "all"], tool.security_alerts_threshold)
        ])
      )
    ])
    error_message = "required_code_scanning needs at least one tool with valid alert thresholds."
  }

  validation {
    condition = alltrue([
      for entry in values(var.organization_rulesets) :
      (entry.rules.file_path_restriction == null ? true : length(entry.rules.file_path_restriction) >= 1) &&
      (entry.rules.file_extension_restriction == null ? true : length(entry.rules.file_extension_restriction) >= 1) &&
      (entry.rules.max_file_size == null ? true : (entry.rules.max_file_size >= 1 && entry.rules.max_file_size <= 100)) &&
      (entry.rules.max_file_path_length == null ? true : (entry.rules.max_file_path_length >= 1 && entry.rules.max_file_path_length <= 32767)) &&
      (entry.conditions.repository_property == null ? true : alltrue([
        for property in concat(entry.conditions.repository_property.include, entry.conditions.repository_property.exclude) :
        contains(["custom", "system"], property.source)
      ]))
    ])
    error_message = "Restriction lists need at least one entry; max_file_size is 1-100, max_file_path_length is 1-32767, and repository property sources are custom or system."
  }

  validation {
    condition = alltrue([
      for entry in values(var.organization_rulesets) :
      entry.conditions.repository_property == null ? true : (
        length(entry.conditions.repository_property.include) + length(entry.conditions.repository_property.exclude) > 0
      )
    ])
    error_message = "A repository_property condition needs at least one include or exclude entry."
  }
}
