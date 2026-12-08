# github/repository-rulesets

Module for GitHub repository and organization rulesets
(`github_repository_ruleset`, `github_organization_ruleset`).

Two maps: `repository_rulesets` entries carry their repository name;
`organization_rulesets` target repositories through the organization
conditions block. Both are keyed by an arbitrary stable identifier.

The module exposes the full v6.13.0 rule set. Rules are target-specific:
branch and tag rulesets use branch/tag rules, push rulesets use only the four
push rules. Repository rulesets additionally support `merge_queue`,
`required_deployments` and `update_allows_fetch_and_merge`; organization
rulesets support `required_workflows`.

## Auth

The provider reads `GITHUB_TOKEN` and `GITHUB_OWNER` from the environment. No
token is committed. Repository rulesets need repository administration write
access; organization rulesets need organization administration write access.
See GitHub's rulesets documentation for the exact fine-grained permission
names.

## Provider versions

- Module floor: `integrations/github >= 6.10.0`.
- Per-feature minimums:

| Feature | Minimum |
|---|---|
| `pull_request.allowed_merge_methods` | 6.10.0 |
| `merge_queue` (repository only) | 6.6.0 |
| `required_code_scanning` | 6.4.0 |
| `do_not_enforce_on_create` | 6.5.0 repository, 6.7.0 organization |
| push targets and push rules | 6.7.0 repository, 6.8.0 organization |
| `max_file_path_length` | 6.8.0 |
| `copilot_code_review` | 6.10.0 |
| `pull_request.required_reviewers` | 6.11.0 |
| organization `repository_property` conditions | 6.12.0 |
| `User` bypass actor (repository) | 6.13.0 |
| `EnterpriseOwner` bypass actor | 6.13.0 |

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `repository_rulesets` | `map(object)` | `{}` | Repository rulesets keyed by arbitrary identifier. |
| `organization_rulesets` | `map(object)` | `{}` | Organization rulesets keyed by arbitrary identifier. |

Plan-time validations: target is `branch`, `tag` or `push`; enforcement is
`disabled`, `active` or `evaluate`; names are 1-100 characters; repository
names match GitHub's name character set; push targets carry only push rules
and branch/tag targets carry only branch/tag rules; branch/tag repository
rulesets require `conditions`, push repository rulesets must not set them;
organization rulesets require exactly one of `repository_name`,
`repository_id` or `repository_property`, and a `repository_property`
selector needs at least one include or exclude entry; bypass actors use valid
types and
modes with the correct `actor_id` presence; enum and numeric ranges for
patterns, merge queue, code scanning and push rules are enforced.

### `repository_rulesets` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `repository` | `string` | — | Repository name. |
| `name` | `string` | — | Ruleset name. |
| `target` | `string` | — | `branch`, `tag` or `push`. |
| `enforcement` | `string` | — | `disabled`, `active` or `evaluate`. |
| `bypass_actors` | `list(object)` | `[]` | `actor_id`, `actor_type`, `bypass_mode`. |
| `conditions` | `object` | `null` | `ref_name.include` / `ref_name.exclude`; required for branch/tag, forbidden for push. |
| `rules` | `object` | — | Rule set; see the rule mapping below. |

### `organization_rulesets` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Ruleset name. |
| `target` | `string` | — | `branch`, `tag` or `push`. |
| `enforcement` | `string` | — | `disabled`, `active` or `evaluate`. |
| `bypass_actors` | `list(object)` | `[]` | Same shape as repository rulesets; `User` is not valid at organization scope. |
| `conditions` | `object` | — | `ref_name`, `repository_name`, `repository_id` or `repository_property`; exactly one repository selector. |
| `rules` | `object` | — | Rule set minus `merge_queue`, `required_deployments` and `update_allows_fetch_and_merge`; adds `required_workflows`. |

### Rule mapping

| Module attribute | Provider block / attribute | Scope |
|---|---|---|
| `creation`, `update`, `deletion`, `non_fast_forward`, `required_linear_history`, `required_signatures` | same name | both |
| `update_allows_fetch_and_merge` | same name | repository |
| `pull_request` | `pull_request` | both |
| `pull_request.required_reviewers[*]` | `required_reviewers` → `reviewer` (Team) | both |
| `required_status_checks` | `required_status_checks` → `required_check` | both |
| `required_deployments` | `required_deployments.required_deployment_environments` | repository |
| `merge_queue` | `merge_queue` | repository |
| `required_workflows` | `required_workflows` → `required_workflow` | organization |
| `required_code_scanning` | `required_code_scanning` → `required_code_scanning_tool` | both |
| `copilot_code_review` | `copilot_code_review` | both |
| `file_path_restriction` | `file_path_restriction.restricted_file_paths` | push |
| `file_extension_restriction` | `file_extension_restriction.restricted_file_extensions` | push |
| `max_file_size` | `max_file_size` | push |
| `max_file_path_length` | `max_file_path_length` | push |

## Outputs

`repository_ruleset_ids`, `repository_ruleset_node_ids`,
`repository_ruleset_names`, `organization_ruleset_ids`,
`organization_ruleset_node_ids`, `organization_ruleset_names` — maps of input
key => value.

## Import

- `github_repository_ruleset` ← `<repository>:<ruleset id>`
- `github_organization_ruleset` ← `<ruleset id>`

## Notes

- Rulesets and branch protection are separate mechanisms. Do not mirror the
  same rules in both; pick one. The `modules/github/branch-protection` module
  covers the older branch-protection resource.
- `evaluate` enforcement and the enterprise-only pattern rules
  (`branch_name_pattern`, `tag_name_pattern`, `commit_message_pattern`,
  `commit_author_email_pattern`, `committer_email_pattern`) require the
  appropriate GitHub plan. `required_reviewers` is a beta feature.
- `bypass_actors` is an ordered list, but GitHub returns actors sorted by
  `actor_id`; list them sorted by `actor_id` to keep plans stable.
- `required_workflows[*].repository_id` is a numeric repository ID, and `ref`
  defaults to `master` in the provider; set it explicitly.
- Creating a ruleset on an archived repository fails.
- `required_status_checks.required_check.integration_id` is a GitHub App ID;
  leaving it null falls back to the provider's `0` ("any source").
- `copilot_code_review` depends on the pull request author's Copilot access
  and billing; see GitHub's Copilot code review documentation.
- `repository_property` conditions use `source = "custom"` (the default) or
  `"system"`.

## Example

```hcl
repository_rulesets = {
  "example-repo:main" = {
    repository  = "example-repo"
    name        = "main"
    target      = "branch"
    enforcement = "active"

    conditions = {
      ref_name = {
        include = ["~DEFAULT_BRANCH"]
      }
    }

    rules = {
      pull_request = {
        required_approving_review_count = 1
        allowed_merge_methods           = ["squash"]
      }
      required_status_checks = {
        strict_required_status_checks_policy = true
        required_checks = [
          { context = "ci" }
        ]
      }
      required_linear_history = true
    }
  }
}

organization_rulesets = {
  "branch-protection" = {
    name        = "branch-protection"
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
}
```
