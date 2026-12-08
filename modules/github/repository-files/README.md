# github/repository-files

Map-keyed module for files committed to GitHub repositories
(`github_repository_file`).

Each entry manages one file on one branch. The map key is an arbitrary stable
identifier; the usual convention is `<repository>:<path>`. Branch defaults to
the repository's default branch when omitted.

## Auth

The provider reads `GITHUB_TOKEN` and `GITHUB_OWNER` from the environment. No
token is committed. The token needs repository contents write access. See
GitHub's fine-grained token documentation for the exact permission name.

## Provider versions

- Module floor: `integrations/github >= 6.0.0`.
- `github_repository_file` has existed since before provider v5.0.0; nothing
  in this module needs a newer feature.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `files` | `map(object)` | — | Repository files keyed by arbitrary identifier. |

Plan-time validations: repository names match GitHub's name character set;
file paths are non-empty and do not start with `/`; `commit_author` and
`commit_email` are both set or both null; the same repository, branch and file
combination does not appear under two keys.

### `files` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `repository` | `string` | — | Repository name. |
| `file` | `string` | — | File path within the repository. |
| `content` | `string` | — | File content. |
| `branch` | `string` | `null` | Branch to commit to; defaults to the repository default branch. |
| `commit_message` | `string` | `null` | Commit message for create, update and delete. |
| `commit_author` | `string` | `null` | Commit author name; requires `commit_email`. |
| `commit_email` | `string` | `null` | Commit author email; requires `commit_author`. |
| `overwrite_on_create` | `bool` | `false` | Overwrite an existing file instead of failing on create. |

## Outputs

`file_paths` — map of key => file path; `commit_shas` — map of key => commit
SHA; `blob_shas` — map of key => blob SHA; `refs` — map of key => branch/ref.

## Import

- `github_repository_file` ← `<repository>:<path>:<branch>` (empty branch
  segment for the default branch; any `:` in the path is escaped as `??`).

## Notes

- The branch must already exist. The provider's `autocreate_branch` option is
  deprecated and is not exposed by this module; create the branch with
  `github_branch` or another resource first.
- `branch` and `file` are `ForceNew`.
- File content is stored in Terraform state and every change or delete is a
  commit. When managing several files on one branch, use `-parallelism=1`;
  concurrent commits to the same ref can fail.
- Branch protection that requires pull requests or signed commits blocks
  direct writes. GitHub App tokens may omit `commit_author` and
  `commit_email` so GitHub signs the commit.
- With `overwrite_on_create = false` (the default), creation fails if the path
  already exists.
- A file deleted out-of-band is removed from state at refresh and re-created
  at the next apply. Destroying a file in an archived repository drops it
  from state without deleting it, because archived repositories are
  read-only.

## Example

```hcl
files = {
  "example-repo:.github/CODEOWNERS" = {
    repository     = "example-repo"
    file           = ".github/CODEOWNERS"
    content        = "* @example-org/platform\n"
    commit_message = "Managed by Terraform"
  }
  "example-repo:.gitignore" = {
    repository          = "example-repo"
    file                = ".gitignore"
    content             = "**/*.tfstate\n"
    branch              = "main"
    commit_message      = "Managed by Terraform"
    commit_author       = "Terraform"
    commit_email        = "terraform@example.com"
    overwrite_on_create = true
  }
}
```
