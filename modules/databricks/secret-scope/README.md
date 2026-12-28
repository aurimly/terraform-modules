# databricks/secret-scope

Map-keyed module for **Databricks-backed** secret scopes
(`databricks_secret_scope`), their per-principal ACLs
(`databricks_secret_acl`), and module-created secret keys
(`databricks_secret`). Each entry in `secret_scopes` creates one scope; entries
in its `acls` and `secrets` maps create ACL and secret resources with flattened
addresses `<scope_key>/<acl_key>` and `<scope_key>/<secret_key>`.

Requires the `databricks` provider (`databricks/databricks`) version 1.135.0 or
newer and Terraform/OpenTofu 1.11.0 or newer for the write-only
`string_value_wo` argument. Uses a **workspace-level provider**; configure it
at the consumer unit. Azure Key Vault-backed scopes and Unity Catalog
`databricks_secret_uc` secrets are out of scope.

## Scope and issuer access

- The module creates Databricks-backed scopes only and omits
  `initial_manage_principal`. Omitting it does **not** mean "no initial
  administrator": the provider creates the scope with an initial `MANAGE` grant
  for the **applying identity** (the API request issuer's user identity). This
  grant comes from the scope initialization field `initial_manage_principal`,
  which is not stored in state and is not recovered by scope import; it is not
  a separately manageable initialization record.
- Grant intended principals explicitly through `acls`. The implicit issuer
  `MANAGE` grant is not managed by this module. If the issuer's ACL exists as
  an explicit principal ACL, it can separately be read/imported by
  `<scope_name>|||<principal>` like any other explicit ACL, but scope import
  itself cannot recover the initialization field or create a module ACL
  resource for it. The provider's secret ACL delete handler skips deleting a
  `MANAGE` ACL only when the principal equals the current user name exactly;
  this is not general lockout protection: a later ACL upsert can still
  overwrite or downgrade the caller.
- Secret ACLs are **per-principal upserts**, not a closed list. Removing an ACL
  entry deletes that principal's ACL; pre-existing ACLs (for example a `users`
  grant from a scope created outside Terraform) are not revoked by import or
  apply. The strongest effective grant wins; `WRITE` includes `READ`, and
  `MANAGE` is required to edit ACLs. Weaker direct ACLs cannot cap a stronger
  group grant.
- Permission changes on an ACL are ForceNew delete-then-create: expect a brief
  access gap, and a failed create after delete can leave the ACL absent. Do
  not weaken or remove the applying identity's management access while writing
  secrets or verifying ACLs.
- Import a scope by name only after independently confirming it is
  Databricks-backed and reviewing its existing ACLs; import does not recover
  the scope initialization `initial_manage_principal` or revoke existing
  grants. Scopes and ACLs are separately importable; see
  [Import](#import). Deleting the scope destroys all its keys, including keys
  not managed here; keep independent backups and use one writer.

## Secret payloads

- Secrets are **module-created and module-owned only**. Do not import or adopt
  existing secret keys into this module. Secret import reads metadata only
  (not the value or the local write-only version), so the first configured
  version after import can overwrite the live key.
- Secret values are passed in the separate `sensitive` map
  `secret_values`, keyed `<scope_key>/<secret_key>` (using the map keys, not
  the scope name or secret key name). The module validates that the keys match
  the configured secrets exactly in both directions, and that every value is a
  non-empty string; values are not trimmed. Pass only `string_value_wo` with
  `string_value_wo_version`; the plaintext `string_value` path is never used.
- `string_value_wo` keeps the payload out of **resource state**, but it is
  still an ordinary input variable: values can appear in saved plans, logs,
  root/upstream state and remote execution state. Sensitive values are not
  ephemeral inputs and ephemeral caller values are unsupported; do not expect
  plan-file secrecy. Never print the values or put them in outputs.
- Increment `string_value_wo_version` for every rotation. Changing only the
  payload value does not trigger a write because write-only values are not
  stored; a new version triggers `PutSecret` and overwrites the existing key.
  A version decrement or state rollback does not retrieve old material.
- Removing a secret entry deletes the key. Renaming or replacing a scope
  destroys **all** keys in that scope, including keys not managed here. Check
  key absence before creating; a preflight check cannot exclude a concurrent
  `PutSecret`. Keep independent backups if recovery may be needed.
- Operational limits: the provider documents a 128 KB payload limit per value
  and 1,000 secrets per scope. No numeric ACL quota is established by the
  pinned provider docs/SDK.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `secret_scopes` | `map(object)` | `{}` | Scopes keyed by arbitrary stable IDs. |
| `secret_values` | `map(string)` | `{}` | Sensitive secret payloads keyed `<scope_key>/<secret_key>`; must match configured secrets exactly. |

Plan-time validation: map keys are non-empty; scope map keys and child ACL or
secret map keys contain no `/`; scope names and secret keys match
`^[A-Za-z0-9_.-]{1,128}$` (deliberately narrower than the provider regex,
which also allows `@` and `/`); scope names and secret keys are unique
case-insensitively within their namespace; ACL principals are non-empty and
unique case-insensitively per scope; ACL permissions are `READ`, `WRITE` or
`MANAGE` (case-insensitive, normalized to uppercase); secret versions are
positive whole numbers; and `secret_values` keys equal the flattened secret
keys exactly, with non-null non-empty values.

### `secret_scopes` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Secret scope name. ForceNew; matches `^[A-Za-z0-9_.-]{1,128}$`. |
| `acls` | `map(object)` | `{}` | Per-principal ACLs keyed by arbitrary child IDs. |
| `secrets` | `map(object)` | `{}` | Module-created secret keys keyed by arbitrary child IDs. |

`acls` entry:

| Attribute | Type | Default | Description |
|---|---|---|---|
| `principal` | `string` | — | User email, group name or service principal application ID. Unique per scope. |
| `permission` | `string` | — | `READ`, `WRITE` or `MANAGE` (case-insensitive). ForceNew on change. |

`secrets` entry:

| Attribute | Type | Default | Description |
|---|---|---|---|
| `key` | `string` | — | Secret key name inside the scope. ForceNew. |
| `string_value_wo_version` | `number` | — | Positive integer version; increment to trigger a `PutSecret` write. |

## Outputs

| Name | Description |
|---|---|
| `scope_ids` | Map of scope key => provider ID (scope name). |
| `scope_names` | Map of scope key => scope name. |
| `acl_ids` | Map of flattened `<scope_key>/<acl_key>` => `<scope_name>\|\|\|<principal>`. |
| `secret_ids` | Map of flattened `<scope_key>/<secret_key>` => `<scope_name>\|\|\|<key>`. |
| `secret_config_references` | Map of flattened secret key => `{{secrets/<scope>/<key>}}`. |

## Example

The caller supplies each payload as a sensitive input variable (for example
`var.example_secret_value`, declared `sensitive = true` in the caller). The
module arguments are input-only:

```hcl
secret_scopes = {
  "app" = {
    name = "example-app"
    acls = {
      "engineers" = {
        principal  = "example-engineers"
        permission = "READ"
      }
      "deployers" = {
        principal  = "11111111-2222-3333-4444-555555555555"
        permission = "WRITE"
      }
    }
    secrets = {
      "api-token" = {
        key                     = "api_token"
        string_value_wo_version = 1
      }
    }
  }
}

secret_values = {
  "app/api-token" = var.example_secret_value
}
```

## Import

Scopes and explicit ACLs are separately importable. Confirm the scope is
Databricks-backed and review existing ACLs first; the scope initialization
field `initial_manage_principal` is not imported or recovered by scope import
(including the initial issuer `MANAGE` grant), although an existing explicit
ACL for any principal, including the issuer, can be imported by
`<scope_name>|||<principal>`. Import does not revoke existing grants such as
`users`. Secrets are module-created only: do not import or adopt secret keys,
because metadata-only read means the first configured version can overwrite
live material.

```hcl
terraform import 'databricks_secret_scope.this["app"]' 'example-app'
terraform import 'databricks_secret_acl.this["app/engineers"]' 'example-app|||example-engineers'
```

## Notes

- Stable map keys matter: moving a target between keys can destroy the old
  address's ACL (including after a new address writes), removing access; do
  not assume old addresses delete first. Use deliberate state moves rather
  than re-keying, use one writer, and serialize writers against concurrent
  secret writes and ACL edits. Keep independent backups for secret material.
- The provider has no enum guard on `secret_acl.permission`; the module's
  validation and uppercasing are the plan-time gate.
- Case-folded duplicate checks for secret keys are conservative; the API may
  treat keys case-sensitively, but the module rejects names differing only by
  case.
- Map keys must be known at plan time; explicit null entries are outside the
  contract. `string_value_wo` requires Terraform/OpenTofu 1.11+ and a provider
  that supports write-only arguments (floor 1.135.0).
