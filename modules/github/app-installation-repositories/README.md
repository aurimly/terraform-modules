# github/app-installation-repositories

Map-keyed module for GitHub App installation repository access
(`github_app_installation_repositories`), one authoritative selected
repository set per installation.

## Auth

The provider reads `GITHUB_TOKEN` and `GITHUB_OWNER` from the environment.
No token is committed.

This resource is not compatible with GitHub App installation
authentication. On import, refresh and before writes the provider calls
`GET /user/installations/{installation_id}/repositories`; that endpoint
accepts only a GitHub App user access token with the `Metadata` repository
permission (read). Fine-grained personal access tokens are listed for the
add/remove endpoints, not for this read.

The `github_repository` lookup also reads Pages configuration when the
repository has Pages enabled; if its Pages site is not public, the token
additionally needs the `Pages` repository permission (read). License lookup
only needs `Metadata` read.

The user access token also needs GitHub App installation repository access
at write level to add or remove repositories, and the authenticated user
must have admin access to every selected repository. The list endpoint is
filtered to repositories the authenticated user can access, so the token
must see every repository already granted to the installation; unseen
grants cannot be reconciled. A classic PAT with only `repo`/`workflow`
cannot list `/user/installations` and refresh can fail with 403.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `installations` | `map(object)` | `{}` | Selected repository sets keyed by arbitrary stable identifier. Keys are not installation IDs and are not sent to GitHub; `installation_id` is. |

### `installations` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `installation_id` | `string` | — | Canonical positive decimal GitHub App installation ID (digits with no leading zeros). Must be unique across keys. |
| `selected_repositories` | `list(string)` | — | Non-empty list of repository names; each 1-100 characters of letters, digits, `-`, `_` and `.`; no case-insensitive duplicates within an entry. Names are resolved to GitHub's canonical spelling before use. |

### Authoritative selected set

Each resource manages the complete set of repositories selected for one
installation: repositories granted outside this configuration are removed
on the next apply. Import the existing installation first to adopt its
current selected repositories into state. Do not combine with
`github_app_installation_repository` on the same installation. The app
installation and every selected repository must belong to the same
organization or user account.

The module looks up every configured repository through
`data "github_repository"` and passes GitHub's canonical repository spelling
to the resource. The provider reconciles installation repositories by
exact name, so canonicalizing avoids a case-mismatch path that could
otherwise remove an existing repository grant. The lookup requires the
repository to exist, be visible to the token and resolve to the same name
case-insensitively under the configured `GITHUB_OWNER`; renames and
transfer redirects are rejected (use the current canonical name). The plan
fails otherwise.

## Outputs

| Name | Type | Description |
|---|---|---|
| `installation_ids` | `map(string)` | Key => installation ID. |
| `selected_repositories` | `map(list(string))` | Key => sorted canonical selected repository names. |
| `ids` | `map(string)` | Key => resource ID (the installation ID). |

## Import

- `github_app_installation_repositories` ← `<installation_id>`

## Notes

- Applies only to apps installed with "Only select repositories". An app
  installed on "All repositories" grants access automatically; this
  resource does not manage that state.
- GitHub does not allow removing the last repository from an installation.
  Destroying the resource removes all but one selected repository and
  leaves an unspecified repository installed. The API method
  `DELETE /app/installations/{installation_id}` is available only to the
  authenticated GitHub App, not to this user-token resource. To revoke
  access, uninstall the app manually in the GitHub UI. Switching the
  installation to all repositories grants access to every repository; it
  is not a cleanup step.
- Changing `installation_id` forces resource replacement.

## Example

```hcl
installations = {
  "example-app" = {
    installation_id = "123456"
    selected_repositories = [
      "example-website",
      "example-api",
    ]
  }
}
```
