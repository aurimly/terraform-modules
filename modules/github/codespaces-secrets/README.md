# github/codespaces-secrets

Module for GitHub Codespaces secrets at repository and organization scope
(`github_codespaces_secret`, `github_codespaces_organization_secret`).

Two flat maps mirror the two provider resources: `repository_secrets` entries
carry their repository, `organization_secrets` are keyed by secret name. The
provider's `plaintext_value` / `encrypted_value` arguments are exposed as
`value` / `value_encrypted`.

## Auth

The provider reads `GITHUB_TOKEN` and `GITHUB_OWNER` from the environment. No
token is committed. Repository secrets need repository administration write
access; organization secrets need organization administration write access
and Codespaces enabled for the organization. See GitHub's Codespaces secrets
documentation for the exact fine-grained permission names.

## Provider versions

- Module floor: `integrations/github >= 6.0.0`.
- `github_codespaces_secret` and `github_codespaces_organization_secret`
  have existed since provider v5.29.0.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `repository_secrets` | `map(object)` | `{}` | Repository Codespaces secrets keyed by arbitrary identifier. |
| `organization_secrets` | `map(object)` | `{}` | Organization Codespaces secrets keyed by secret name. |

Plan-time validations: exactly one of `value` / `value_encrypted` per entry;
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

### `organization_secrets` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `value` | `string` | `null` | Plaintext secret value. |
| `value_encrypted` | `string` | `null` | Base64-encoded value encrypted with the organization public key. |
| `visibility` | `string` | — | `all`, `private` or `selected`. |
| `selected_repository_ids` | `list(number)` | `null` | Numeric repository IDs allowed to use the secret; required when `visibility = "selected"`, null otherwise. |

## Outputs

`repository_secret_names`, `organization_secret_names` — maps of input key =>
secret name; `repository_secret_updated_ats`,
`organization_secret_updated_ats` — computed update timestamps.

## Import

- `github_codespaces_secret` ← `<repository>:<secret_name>`
- `github_codespaces_organization_secret` ← `<secret_name>`

Imported secrets do not carry their value; the first plan after import shows a
value change unless the value is ignored.

## Notes

- Secret values are sensitive in the provider but are stored in Terraform
  state. Treat state as sensitive.
- Every attribute on both resources is `ForceNew`: changing a value,
  visibility or repository allow-list destroys and recreates the secret.
- The organization allow-list is managed inline through
  `selected_repository_ids`. Do not manage the same secret's allow-list with
  `github_codespaces_organization_secret_repositories` anywhere else: the
  provider reads the list back into this attribute, and a separate resource
  would cause a destroy/recreate on every plan.
- `selected_repository_ids` takes numeric repository IDs, not node IDs. The
  `modules/github/repository` module's `repo_ids` output is a node ID; use
  `data "github_repository"`'s `repo_id` or `github_repository.repo_id`.
- Codespaces secrets are separate from Actions and Dependabot secrets; the
  same name can exist in each family without colliding.

## Example

```hcl
repository_secrets = {
  "example-repo:API_KEY" = {
    repository  = "example-repo"
    secret_name = "API_KEY"
    value       = var.example_api_key
  }
}

organization_secrets = {
  "SHARED_TOKEN" = {
    value                   = var.example_shared_token
    visibility              = "selected"
    selected_repository_ids = [123456789]
  }
}
```
