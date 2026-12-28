# databricks/group

Map-keyed module for module-created **account-level** Databricks groups
(`databricks_group`). Each entry in `groups` creates one account group.

This module is for **new groups created by Terraform only**. It does not
manage group membership and does not support importing, adopting or recovering
existing groups; see
[Account provider and creation-only contract](#account-provider-and-creation-only-contract)
and [Membership is out of scope](#membership-is-out-of-scope).

Requires the `databricks` provider (`databricks/databricks`) version 1.113.0 or
newer (`api` selector support), with the provider configured against a
conventional account host (`https://accounts.cloud.databricks.com` on AWS or
`https://accounts.azuredatabricks.net` on Azure) and an `account_id`.

## Account provider and creation-only contract

- The module hardcodes `api = "account"` so configured operations always use
  the account SCIM API. A workspace host is unsupported; creating a group here
  does not grant workspace access or entitlements. Assign workspace access
  separately (account `databricks_mws_permission_assignment`, or the equivalent
  console/API workflow).
- Do not import existing account groups into this module. Import does not carry
  the `api` selector, and on unified hosts the import read can be routed to
  workspace SCIM (`api.databricks.com` is unsupported for imports/recovery).
  Even on a conventional account host the first reconcile after import can
  rewrite fields and replay group state through a PUT (see provider caveats).
- Unified-host configured operations are outside the supported contract as
  well; the module targets the conventional account hosts only.
- If state is lost or an entry is removed, recovery is an out-of-band,
  separately authorized process. Deletion is unconditional and affects every
  workspace where the group is assigned.

## Membership is out of scope

- There is no `members` input and no `databricks_group_member` resource in this
  module. Manage membership through IdP/SCIM provisioning or a separate module.
- A caller reusing an older `members` shape does not get membership management:
  Terraform object-type conversion silently drops extra attributes before
  validation, so the plan can succeed as a group-only plan with none of the
  intended access. Check the plan addresses and the README contract, not just a
  successful plan.
- `users` and `admins` are reserved built-in group names and are rejected
  case-insensitively.

## Destroy and update semantics

- Group deletion is unconditional and removes the account group across every
  workspace it is assigned to.
- Renaming a group affects name-based grants and references; review those
  before changing `display_name`.
- Changing `external_id` forces replacement of the group (delete and recreate),
  which drops memberships and assignments. Set it at creation only.
- Any update (such as a `display_name` rename) uses the provider's group PUT,
  which reads and replays the current membership snapshot and copies `roles`
  even though the read projection does not request roles. A concurrent
  membership change can be replayed stale, and group roles or entitlements can
  be cleared. Snapshot roles, entitlements and memberships before any update
  and serialize against external writers.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `groups` | `map(object)` | `{}` | Account groups keyed by an arbitrary stable ID. |

Plan-time validation: map keys are non-empty; each entry sets a non-empty
`display_name`; `display_name` is not `users` or `admins` case-insensitively;
`external_id` is non-blank when set; and `display_name` values are unique
case-insensitively within the map.

### `groups` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `display_name` | `string` | — | Account group display name. Unique case-insensitively within the map; changing it updates via group PUT (see caveats). |
| `external_id` | `string` | `null` | External identity-provider ID. ForceNew; forces group replacement. |

## Outputs

| Name | Description |
|---|---|
| `group_ids` | Map of group key => Databricks SCIM group ID. |
| `group_names` | Map of group key => group display name. |

The SCIM group ID is the value required by membership/assignment APIs; the
display name is not a substitute for the SCIM ID.

## Example

```hcl
groups = {
  "data-analysts" = {
    display_name = "Example Data Analysts"
  }
  "data-engineers" = {
    display_name = "Example Data Engineers"
    external_id  = "example-external-group-id"
  }
}
```

## Provider caveats

- Group updates read the current membership snapshot and PUT it back with
  roles/entitlements handling; avoid managing groups that have account roles or
  external concurrent membership edits.
- Roles, entitlements, membership, workspace assignments and the experimental
  `force` adoption flag are intentionally not exposed.
- Map keys must be known at plan time; explicit null entries are outside the
  contract.
