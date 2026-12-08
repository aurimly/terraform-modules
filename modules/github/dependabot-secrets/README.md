# github/dependabot-secrets

Module for GitHub Dependabot secrets at repository and organization scope
(`github_dependabot_secret`, `github_dependabot_organization_secret`,
`github_dependabot_organization_secret_repositories`).

Two flat maps mirror the two provider resources: `repository_secrets` entries
carry their repository, `organization_secrets` are keyed by secret name. An
organization secret with `visibility = "selected"` gets its allow-list through
the separate repositories resource.

## Auth

The provider reads `GITHUB_TOKEN` and `GITHUB_OWNER` from the environment. No
token is committed. Repository secrets need repository administration write
access; organization secrets need organization administration write access.
See GitHub's Dependabot secrets documentation for the exact fine-grained
permission names.

## Provider versions

- Module floor: `integrations/github >= 6.12.0`.
- `value` / `value_encrypted` were added in v6.12.0. The older
  `plaintext_value` / `encrypted_value` arguments are deprecated and are not
  exposed by this module.
- The inline `selected_repository_ids` argument on the organization secret is
  deprecated since v6.11.0; this module uses the separate allow-list resource.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `repository_secrets` | `map(object)` | `{}` | Repository Dependabot secrets keyed by arbitrary identifier. |
| `organization_secrets` | `map(object)` | `{}` | Organization Dependabot secrets keyed by secret name. |

Plan-time validations: exactly one of `value` / `value_encrypted` per entry;
`key_id` is required with `value_encrypted` and null with `value`;
`value_encrypted` is base64; secret names use letters, digits and underscores
and do not start with a digit; the same `(repository, secret_name)` pair does
not appear under two repository keys.

### `repository_secrets` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `repository` | `string` | — | Repository name. |
| `secret_name` | `string` | — | Secret name. |
| `value` | `string` | `null` | Plaintext secret value. |
| `value_encrypted` | `string` | `null` | Base64-encoded value encrypted with the repository public key. |
| `key_id` | `string` | `null` | Public key ID used for `value_encrypted`. |

### `organization_secrets` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `value` | `string` | `null` | Plaintext secret value. |
| `value_encrypted` | `string` | `null` | Base64-encoded value encrypted with the organization public key. |
| `key_id` | `string` | `null` | Public key ID used for `value_encrypted`. |
| `visibility` | `string` | — | `all`, `private` or `selected`. |
| `selected_repository_ids` | `list(number)` | `null` | Numeric repository IDs allowed to use the secret; required when `visibility = "selected"`, null otherwise. |

## Outputs

`repository_secret_names`, `organization_secret_names` — maps of input key =>
secret name; `repository_secret_updated_ats`,
`organization_secret_updated_ats` — computed update timestamps.

## Import

- `github_dependabot_secret` ← `<repository>:<secret_name>`
- `github_dependabot_organization_secret` ← `<secret_name>`
- `github_dependabot_organization_secret_repositories` ← `<secret_name>`

Imported secrets do not carry their value; the first plan after import shows a
value change unless the value is ignored.

## Notes

- Secret values are sensitive in the provider but are stored in Terraform
  state. Treat state as sensitive. `value_encrypted` keeps plaintext out of
  the configuration, but the encrypted blob is still in state.
- The organization allow-list resource owns the selected-repository list. Do
  not manage the same secret's allow-list elsewhere, including through the
  singular `github_dependabot_organization_secret_repository` resource.
- `selected_repository_ids` takes numeric repository IDs, not node IDs. The
  `modules/github/repository` module's `repo_ids` output is a node ID; use
  `data "github_repository"`'s `repo_id` or `github_repository.repo_id`.
- Dependabot secrets are separate from Actions and Codespaces secrets; the
  same name can exist in each family without colliding.
- Dependabot must be enabled for the repository or organization for the
  secrets to be usable.

## Example

```hcl
repository_secrets = {
  "example-repo:DEPENDABOT_TOKEN" = {
    repository  = "example-repo"
    secret_name = "DEPENDABOT_TOKEN"
    value       = var.example_dependabot_token
  }
}

organization_secrets = {
  "SHARED_DEPENDABOT_TOKEN" = {
    value                   = var.example_shared_token
    visibility              = "selected"
    selected_repository_ids = [123456789]
  }
}
```
