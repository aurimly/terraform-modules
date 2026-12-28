# databricks/user

Map-keyed module for module-created **account-level** Databricks users
(`databricks_user`). Each entry in `users` creates one account user with an
explicit active state.

This module is for **new identities created by Terraform only**. It does not
support importing, adopting or recovering existing users; see
[Account provider and creation-only contract](#account-provider-and-creation-only-contract).

Requires the `databricks` provider (`databricks/databricks`) version 1.113.0 or
newer (`api` selector support), with the provider configured against a
conventional account host (`https://accounts.cloud.databricks.com` on AWS or
`https://accounts.azuredatabricks.net` on Azure) and an `account_id`.

## Account provider and creation-only contract

- The module hardcodes `api = "account"` so configured operations always use
  the account SCIM API. A workspace host is unsupported; provisioning a user
  here does not grant workspace access or entitlements. Assign workspace access
  separately (account `databricks_mws_permission_assignment` and
  `databricks_entitlements`, or the equivalent console/API workflow).
- Do not import existing account users into this module. Import does not carry
  the `api` selector, and on unified hosts the import read can be routed to
  workspace SCIM (`api.databricks.com` is unsupported for imports/recovery).
  Even on a conventional account host, the first reconcile after import can
  rewrite `api`, `active` or deletion fields, and identity changes can replace
  the object. No import address is supported.
- Unified-host configured operations are outside the supported contract as
  well; the module targets the conventional account hosts only.
- If state is lost or an entry is removed, recovery is an out-of-band,
  separately authorized process. Replaying the map can conflict with the
  deactivated identity or create a different object; do not assume the original
  SCIM ID, memberships or access are restored.

## Destroy semantics

- `active` is required so an existing inactive user cannot be silently
  reactivated by an omitted default. Setting `active = false` retains the user
  and its assets; setting `active = true` may undo an out-of-band suspension.
- Removing an entry sends a delete. With `disable_as_user_deletion = true`
  (the default, matching account-level provider behavior) the user is
  deactivated with a PATCH and dropped from state; with
  `disable_as_user_deletion = false` the account user is permanently deleted.
- Account deactivation is not reversible by replaying the map; deletion is
  permanent. Neither operation restores groups, roles or workspace assignments.
- Changing `user_name` forces replacement of the user; a changed username is a
  new identity, not a rename. `external_id` is a SCIM external identifier, not
  a Databricks username replacement.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `users` | `map(object)` | `{}` | Account users keyed by an arbitrary stable ID. |

Plan-time validation: map keys are non-empty; each entry sets a non-empty
`user_name`; `display_name` and `external_id` are non-blank when set; and
`user_name` values are unique case-insensitively within the map.

### `users` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `user_name` | `string` | — | Account user email/username. ForceNew; case-only differences are suppressed by the provider's diff-suppress function (not evidence of normalization). |
| `display_name` | `string` | `null` | Display name (optional). |
| `external_id` | `string` | `null` | External identity-provider ID. |
| `active` | `bool` | — | Required explicit active state. `false` deactivates but preserves the user and assets. |
| `disable_as_user_deletion` | `bool` | `true` | On removal, `true` deactivates via PATCH and drops state; `false` permanently deletes the account user. |

## Outputs

| Name | Description |
|---|---|
| `user_ids` | Map of user key => Databricks SCIM user ID (not the email address). |
| `user_names` | Map of user key => Databricks `user_name`. |

The SCIM ID is the value accepted by `members`/assignment APIs; the email
address is not a substitute for the SCIM ID in account API calls.

## Example

```hcl
users = {
  "analyst" = {
    user_name    = "analyst@example.com"
    display_name = "Example Analyst"
    active       = true
  }
  "automation" = {
    user_name                = "automation@example.com"
    display_name             = "Example Automation"
    active                   = true
    disable_as_user_deletion = false
  }
}
```

## Provider caveats

- The provider's update path reads the user's current `groups,roles` and sends
  that snapshot back in a PUT request. Concurrent group or role changes made
  outside this module can be overwritten; serialize external group/role writers
  against applies that update a managed user.
- `display_name` and other optional fields are not used for identity matching;
  only `user_name` identifies the user. External IdP provisioning can create
  duplicate or conflicting identities; the module does not adopt IdP-managed
  objects.
- `force`, `force_delete_repos`, `force_delete_home_dir`, roles, entitlements,
  SP credentials and workspace assignments are intentionally not exposed.
- Map keys must be known at plan time; explicit null entries are outside the
  contract.
