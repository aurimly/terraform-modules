# github/branch-default

Map-keyed module for GitHub default branches (`github_branch_default`).

One resource is created per repository. The map key is the repository name.
Use this module when the default branch has to change or when the branch
name is managed outside the repository resource.

## Auth

The provider reads `GITHUB_TOKEN` (a PAT with `repo` scope, or a fine-grained
PAT with repository administration write access) and `GITHUB_OWNER` from the
environment. No token is committed.

## Provider versions

- Module floor: `integrations/github >= 6.13.0`.
- `wait_for_rename` was added in v6.13.0. `rename` needs v5.17.0 or later.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `default_branches` | `map(object)` | — | Map of default branches keyed by repository name. |

Plan-time validations: repository names match GitHub's name character set;
`wait_for_rename` requires `rename = true`.

### `default_branches` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `branch` | `string` | — | Branch to set as the repository default. |
| `rename` | `bool` | `false` | Rename the current default branch to `branch` instead of requiring `branch` to already exist. |
| `wait_for_rename` | `bool` | `false` | Poll until GitHub propagates a renamed default branch. Only used with `rename = true`. |

## Outputs

`default_branches` — map of repository name => default branch;
`repository_ids` — map of repository name => numeric repository ID.

## Import

- `github_branch_default` ← `<repository>` (e.g. `example-repo`), also usable
  through an `import` block.

## Notes

- Without `rename = true`, the target branch must already exist. Create it
  with `github_branch` (or a repository file commit) before applying.
- `rename = true` renames the current default branch to the requested name.
  It does not create a branch, so the current default branch must exist.
- This resource is incompatible with setting `default_branch` on
  `github_repository` anywhere else: both manage the same GitHub setting and
  plans will always show a diff. The `modules/github/repository` module does
  not set it, so the two modules can be used together.
- Destroying this resource only drops it from state; the provider does not
  change or reset the repository's default branch.

## Example

```hcl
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
```
