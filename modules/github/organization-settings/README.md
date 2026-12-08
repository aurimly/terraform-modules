# github/organization-settings

Singleton module for GitHub organization settings
(`github_organization_settings`).

The organization has exactly one settings object, so the module takes a single
`settings` variable rather than a map. `billing_email` is required by the
provider; every other attribute is optional and falls back to the provider
default when left null.

## Auth

The provider reads `GITHUB_TOKEN` and `GITHUB_OWNER` from the environment. No
token is committed. The token needs organization owner access and the
`admin:org` scope (or the equivalent fine-grained organization administration
permissions). See GitHub's organization settings documentation for the exact
permission names.

## Provider versions

- Module floor: `integrations/github >= 6.0.0`.
- The full current schema has existed since provider v5.3.0; nothing in this
  module needs a newer feature.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `settings` | `object` | — | Organization settings. |

Plan-time validations: `billing_email` looks like an email address;
`default_repository_permission` is `read`, `write`, `admin` or `none`.

### `settings` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `billing_email` | `string` | — | Billing email (required by the provider). |
| `company` | `string` | `null` | Company name. |
| `blog` | `string` | `null` | Blog URL. |
| `email` | `string` | `null` | Public organization email. |
| `twitter_username` | `string` | `null` | Twitter username. |
| `location` | `string` | `null` | Location. |
| `name` | `string` | `null` | Display name. |
| `description` | `string` | `null` | Description. |
| `has_organization_projects` | `bool` | provider default `true` | Enable organization projects. |
| `has_repository_projects` | `bool` | provider default `true` | Enable repository projects. |
| `default_repository_permission` | `string` | provider default `"read"` | Default member permission: `read`, `write`, `admin` or `none`. |
| `members_can_create_repositories` | `bool` | provider default `true` | Allow members to create repositories. |
| `members_can_create_internal_repositories` | `bool` | `null` | Allow members to create internal repositories; Enterprise organizations only. |
| `members_can_create_private_repositories` | `bool` | provider default `true` | Allow members to create private repositories. |
| `members_can_create_public_repositories` | `bool` | provider default `true` | Allow members to create public repositories. |
| `members_can_create_pages` | `bool` | provider default `true` | Allow members to create Pages sites. |
| `members_can_create_public_pages` | `bool` | provider default `true` | Allow members to create public Pages sites. |
| `members_can_create_private_pages` | `bool` | provider default `true` | Allow members to create private Pages sites. |
| `members_can_fork_private_repositories` | `bool` | provider default `false` | Allow members to fork private repositories. |
| `web_commit_signoff_required` | `bool` | provider default `false` | Require commit signoff on the web. |
| `advanced_security_enabled_for_new_repositories` | `bool` | provider default `false` | Enable advanced security for new repositories. |
| `dependabot_alerts_enabled_for_new_repositories` | `bool` | provider default `false` | Enable Dependabot alerts for new repositories. |
| `dependabot_security_updates_enabled_for_new_repositories` | `bool` | provider default `false` | Enable Dependabot security updates for new repositories. |
| `dependency_graph_enabled_for_new_repositories` | `bool` | provider default `false` | Enable the dependency graph for new repositories. |
| `secret_scanning_enabled_for_new_repositories` | `bool` | provider default `false` | Enable secret scanning for new repositories. |
| `secret_scanning_push_protection_enabled_for_new_repositories` | `bool` | provider default `false` | Enable secret scanning push protection for new repositories. |

## Outputs

`id` — numeric organization ID; `billing_email` — configured billing email.

## Import

- `github_organization_settings` ← `<numeric organization id>` (from
  `GET /orgs/{org}`).

## Notes

- **Import first.** Applying with attributes omitted writes the provider
  defaults over the live organization settings. Import the organization,
  copy every live value into `settings`, confirm a clean plan, and only then
  apply. On the first create (without an import) the provider sends only
  fields where `GetOk` is true: every `Default: true` field is written, while
  explicit `false` values and empty strings are silently dropped until the
  next apply. The import-first procedure avoids that create quirk.
- **Destroying the resource overwrites the real billing email with
  `email@example.com`.** It does not revert the other settings. Prefer
  removing the resource from state (`removed {}` or `state rm`) over
  destroying it.
- This is a singleton: one instance per organization. Do not manage the same
  settings in another module or manually.
- `members_can_create_internal_repositories` is Enterprise-only.
- The `*_for_new_repositories` attributes are defaults for repositories
  created after the setting changes; they do not retroactively change
  existing repositories.

## Example

```hcl
settings = {
  billing_email                 = "billing@example.com"
  name                          = "Example Org"
  description                   = "Example organization"
  default_repository_permission = "read"

  members_can_create_repositories         = true
  members_can_create_private_repositories = true
  members_can_create_public_repositories  = false
  members_can_fork_private_repositories   = false
  web_commit_signoff_required             = true

  dependabot_alerts_enabled_for_new_repositories               = true
  dependabot_security_updates_enabled_for_new_repositories     = true
  dependency_graph_enabled_for_new_repositories                = true
  secret_scanning_enabled_for_new_repositories                 = true
  secret_scanning_push_protection_enabled_for_new_repositories = true
}
```
