# github/runner-groups

Module for GitHub Actions runner groups and GitHub-hosted (larger) runners
(`github_actions_runner_group`, `github_actions_hosted_runner`).

Runner groups are keyed by an arbitrary identifier. A hosted runner can point
at a group in the same module with `runner_group_key`, or at an existing group
with a literal `runner_group_id`.

## Auth

The provider reads `GITHUB_TOKEN` and `GITHUB_OWNER` from the environment. No
token is committed. Both resources are organization-only and need
organization administration access. See GitHub's Actions runner documentation
for the exact fine-grained permission names.

## Provider versions

- Module floor: `integrations/github >= 6.9.0`.
- Terraform/OpenTofu >= 1.9.0 is required because the hosted-runner
  validations reference `runner_groups`.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `runner_groups` | `map(object)` | `{}` | Organization runner groups keyed by arbitrary identifier. |
| `hosted_runners` | `map(object)` | `{}` | GitHub-hosted runners keyed by arbitrary identifier. |

Plan-time validations: runner names are 1-64 characters of letters, digits,
`.`, `_` or `-`; group `visibility` is `all`, `selected` or `private`;
`selected_repository_ids` requires `visibility = "selected"`;
`selected_workflows` requires `restricted_to_workflows = true`; image source
is `github`, `partner` or `custom`; exactly one of `runner_group_key` /
`runner_group_id` is set; `runner_group_key` exists in `runner_groups`.

### `runner_groups` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Runner group name. |
| `visibility` | `string` | — | `all`, `selected` or `private`. |
| `allows_public_repositories` | `bool` | `false` | Allow public repositories in the group. |
| `restricted_to_workflows` | `bool` | `false` | Restrict the group to `selected_workflows`. |
| `selected_workflows` | `list(string)` | `null` | Workflows allowed to run in the group. |
| `selected_repository_ids` | `list(number)` | `null` | Numeric repository IDs allowed to use the group. |

### `hosted_runners` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Hosted runner name. |
| `size` | `string` | — | Machine size, for example `4-core`. |
| `runner_group_key` | `string` | `null` | Key in `runner_groups`. |
| `runner_group_id` | `number` | `null` | Existing runner group ID. |
| `maximum_runners` | `number` | `null` | Maximum number of runners to scale to. |
| `public_ip_enabled` | `bool` | `false` | Assign a static public IP. |
| `image_version` | `string` | `null` | Image version for custom images. |
| `image` | `object` | — | `id` (string) and `source` (`github`, `partner`, `custom`). |
| `timeouts` | `object` | `null` | `delete` timeout, for example `15m`. |

## Outputs

`runner_group_ids`, `runner_group_names`, `hosted_runner_ids`,
`hosted_runner_names` — maps of key => ID or name;
`hosted_runner_runner_group_ids` — map of hosted runner key => numeric runner
group ID.

## Import

- `github_actions_runner_group` ← `<group_id>`
- `github_actions_hosted_runner` ← `<runner_id>`

## Notes

- Both resources are organization-only. Enterprise-level runner groups are
  inherited and cannot be managed here.
- `visibility = "private"` is accepted by the provider but documented as not
  currently supported due to GitHub API limitations; prefer `all` or
  `selected`.
- The provider schema also has an undocumented `image_gen` attribute; it is
  not exposed by this module.
- Hosted (larger) runners require an organization plan that includes them and
  bill per minute. Static public IPs are subject to account limits; query
  `GET /orgs/{org}/actions/hosted-runners/limits` for the current limits.
- Machine images and sizes come from
  `GET /orgs/{org}/actions/hosted-runners/{machine-sizes,images/github-owned}`.
  Image IDs for GitHub-owned images are numeric strings such as `2306`.
- `image` is ForceNew: changing it replaces the runner. `size` is updatable.
- Deletion is asynchronous and polled; `timeouts.delete` defaults to 10
  minutes. Creation can take several minutes.

## Example

```hcl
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
```
