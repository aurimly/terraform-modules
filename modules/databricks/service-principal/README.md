# databricks/service-principal

Map-keyed module for module-created **account-level** Databricks service
principals (`databricks_service_principal`). Each entry in `service_principals`
creates one account service principal with an explicit active state.

This module is for **new identities created by Terraform only**. It does not
support importing, adopting or recovering existing service principals; see
[Account provider and creation-only contract](#account-provider-and-creation-only-contract).

Requires the `databricks` provider (`databricks/databricks`) version 1.113.0 or
newer (`api` selector support), with the provider configured against a
conventional account host (`https://accounts.cloud.databricks.com` on AWS or
`https://accounts.azuredatabricks.net` on Azure) and an `account_id`.

## Account provider and creation-only contract

- The module hardcodes `api = "account"` so configured operations always use
  the account SCIM API. A workspace host is unsupported; provisioning a service
  principal here does not grant workspace access or entitlements. Assign
  workspace access separately (account `databricks_mws_permission_assignment`
  and `databricks_entitlements`, or the equivalent console/API workflow).
- Do not import existing service principals into this module. Import does not
  carry the `api` selector, and on unified hosts the import read can be routed
  to workspace SCIM (`api.databricks.com` is unsupported for imports/recovery).
  Even on a conventional account host, the first reconcile after import can
  rewrite `api`, `active` or deletion fields.
- Unified-host configured operations are outside the supported contract as
  well; the module targets the conventional account hosts only.
- If state is lost or an entry is removed, recovery is an out-of-band,
  separately authorized process. A name-only service principal can receive a
  different generated application ID on recreation; do not assume the original
  SCIM ID, application ID, roles or access are restored.

## Identity and destroy semantics

- At least one of `display_name` and `application_id` is required. For a
  Databricks-managed service principal supply `display_name` (the provider
  generates the application ID). For an Azure-managed service principal supply
  `application_id`; `display_name` is optional when the app ID is supplied.
- `active` is required so an existing inactive service principal cannot be
  silently reactivated by an omitted default. `active = false` retains it;
  `active = true` may undo an out-of-band suspension.
- Removing an entry sends a delete. With `disable_as_user_deletion = true`
  (the default, matching account-level provider behavior) it is deactivated
  with a PATCH and dropped from state; with `disable_as_user_deletion = false`
  it is permanently deleted.
- Changing `application_id` forces replacement; the replacement is a different
  application identity. Account deactivation is not reversible by replaying the
  map.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `service_principals` | `map(object)` | `{}` | Account service principals keyed by an arbitrary stable ID. |

Plan-time validation: map keys are non-empty; each entry sets at least one of
`display_name` or `application_id`, and supplied `display_name`,
`application_id` and `external_id` are non-blank; `application_id` values are
unique case-insensitively within the map.

### `service_principals` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `display_name` | `string` | `null` | Display name. Required for a Databricks-managed service principal. |
| `application_id` | `string` | `null` | Azure-managed application (client) ID UUID. ForceNew; not the SCIM ID. |
| `external_id` | `string` | `null` | External identity-provider ID. |
| `active` | `bool` | — | Required explicit active state. |
| `disable_as_user_deletion` | `bool` | `true` | On removal, `true` deactivates via PATCH and drops state; `false` permanently deletes the account service principal. |

## Outputs

| Name | Description |
|---|---|
| `service_principal_ids` | Map of key => account SCIM service principal ID. This is **not** the application ID. |
| `application_ids` | Map of key => application ID (UUID) used in workspace ACLs and `run_as`. |

`service_principal_name` in `databricks_permissions` and `run_as` takes the
application ID output, not the SCIM ID.

## Example

```hcl
service_principals = {
  "etl-runner" = {
    display_name = "Example ETL Runner"
    active       = true
  }
  "azure-runner" = {
    display_name   = "Example Azure Runner"
    application_id = "11111111-2222-3333-4444-555555555555"
    active         = true
  }
}
```

## Provider caveats

- The provider's update path reads the service principal's current
  `groups,roles` and sends that snapshot back in a PUT request. Concurrent
  group or role changes made outside this module can be overwritten; serialize
  external group/role writers against applies that update a managed service
  principal.
- Roles, entitlements, SP credentials/secrets, workspace assignments and the
  experimental `force` adoption flag are intentionally not exposed.
- On Azure deployments, the provider may require an application ID for managed
  identities; the module does not guess or generate one.
- Map keys must be known at plan time; explicit null entries are outside the
  contract.
