# github/actions-permissions

Module for GitHub Actions permissions at organization and repository scope
(`github_actions_organization_permissions`,
`github_actions_organization_workflow_permissions`,
`github_actions_repository_permissions`,
`github_workflow_repository_permissions`,
`github_actions_repository_access_level`).

The organization object is optional and covers the two organization-wide
policies. The repositories map creates only the concerns that are set on each
entry: repository permissions, repository workflow permissions, repository
access level, or any combination.

## Auth

The provider reads `GITHUB_TOKEN` and `GITHUB_OWNER` from the environment. No
token is committed. Organization policies require organization administration
access. Repository policies require repository administration write access.
See GitHub's Actions permissions documentation for the exact fine-grained
permission names.

## Provider versions

- Module floor: `integrations/github >= 6.11.0`.
- `sha_pinning_required` needs v6.11.0; organization workflow permissions need
  v6.10.0; repository workflow permissions need v6.8.0.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `organization` | `object` | `null` | Optional organization-wide Actions policy. |
| `repositories` | `map(object)` | `{}` | Per-repository Actions settings keyed by arbitrary identifier. |

Plan-time validations: `enabled_repositories` is `all`, `none` or `selected`;
`allowed_actions` is `all`, `local_only` or `selected`; `enabled_repositories_config`
is required when `enabled_repositories` is `selected` and null otherwise;
`allowed_actions_config` may only be set when `allowed_actions` is `selected`
(the provider also accepts `selected` without the block, leaving the allowed
list managed elsewhere); `organization_slug` is required when
`workflow_permissions` is set; `default_workflow_permissions` is `read` or
`write`; `access_level` is `none`, `user`, `organization` or `enterprise`; the
same repository does not appear under two keys.

### `organization` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `organization_slug` | `string` | `null` | Organization slug; required for workflow permissions. |
| `permissions` | `object` | `null` | Organization Actions policy. |
| `workflow_permissions` | `object` | `null` | Organization default workflow token permissions. |

#### `organization.permissions`

| Attribute | Type | Default | Description |
|---|---|---|---|
| `enabled_repositories` | `string` | — | `all`, `none` or `selected`. |
| `allowed_actions` | `string` | `null` | `all`, `local_only` or `selected`. |
| `sha_pinning_required` | `bool` | `null` | Require actions pinned to a full SHA. |
| `allowed_actions_config` | `object` | `null` | `github_owned_allowed`, `patterns_allowed`, `verified_allowed`. |
| `enabled_repositories_config` | `object` | `null` | `repository_ids` (numeric IDs) for `selected`. |

#### `organization.workflow_permissions`

| Attribute | Type | Default | Description |
|---|---|---|---|
| `default_workflow_permissions` | `string` | `"read"` | `read` or `write`. |
| `can_approve_pull_request_reviews` | `bool` | `false` | Allow Actions to approve pull request reviews. |

### `repositories` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `repository` | `string` | — | Repository name. |
| `permissions` | `object` | `null` | Repository Actions permissions; same shape as `organization.permissions` minus `enabled_repositories*`. |
| `workflow_permissions` | `object` | `null` | Repository default workflow token permissions. |
| `access_level` | `string` | `null` | `none`, `user`, `organization` or `enterprise`. |

## Outputs

`organization_permissions_id`, `organization_workflow_permissions_id` — IDs or
null; `repository_permissions_ids`, `repository_workflow_permissions_ids`,
`repository_access_level_ids` — maps of repository key => ID.

## Import

- `github_actions_organization_permissions` ← `<org>`
- `github_actions_organization_workflow_permissions` ← `<org slug>`
- `github_actions_repository_permissions` ← `<repository>`
- `github_workflow_repository_permissions` ← `<repository>`
- `github_actions_repository_access_level` ← `<repository>`

## Notes

- The organization permissions resource is a singleton. Manage it in exactly
  one place. `enabled_repositories = "selected"` replaces the whole
  enabled-repositories list.
- Destroy semantics are security-relevant:
  - destroying organization permissions resets `allowed_actions = "all"` and
    `enabled_repositories = "all"`, opening Actions to every repository and
    every action;
  - destroying repository permissions resets `enabled = true` and
    `allowed_actions = "all"`;
  - destroying the repository access level sets it to `none`;
  - destroying organization workflow permissions resets
    `default_workflow_permissions = "read"` and
    `can_approve_pull_request_reviews = false`.
- `can_approve_pull_request_reviews = true` is a documented security risk.
- Repository allowed-actions settings can be narrower than the organization
  policy, never wider.
- `access_level` is intended for private or internal repositories.
- `sha_pinning_required` is `Optional+Computed`: leaving it null leaves the
  live value unchanged.

## Example

```hcl
organization = {
  organization_slug = "example-org"
  permissions = {
    enabled_repositories = "selected"
    enabled_repositories_config = {
      repository_ids = [123456789]
    }
    allowed_actions = "selected"
    allowed_actions_config = {
      github_owned_allowed = true
      patterns_allowed     = ["actions/checkout@*"]
      verified_allowed     = true
    }
    sha_pinning_required = true
  }
  workflow_permissions = {
    default_workflow_permissions     = "read"
    can_approve_pull_request_reviews = false
  }
}

repositories = {
  "example-repo" = {
    repository = "example-repo"
    permissions = {
      allowed_actions = "selected"
      allowed_actions_config = {
        github_owned_allowed = true
      }
    }
    workflow_permissions = {
      default_workflow_permissions = "read"
    }
    access_level = "organization"
  }
}
```
