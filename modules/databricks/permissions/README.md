# databricks/permissions

Map-keyed module for **authoritative** Databricks workspace object permissions
(`databricks_permissions`). Each entry in `permissions` manages the ACL of
exactly one job, cluster or SQL warehouse.

Requires the `databricks` provider (`databricks/databricks`) version 1.120.0 or
newer (case-insensitive caller comparisons and SQL warehouse `CAN_VIEW`). Uses a
workspace-level provider; configure it at the consumer unit. It manages
workspace object ACLs, not Unity Catalog grants (see `databricks/grants`), Hive
metastore table ACLs, token authorization, service-principal delegation or
owner transfers outside the listed targets.

> `databricks_permissions` is authoritative for its target: applying it
> **replaces** the object's direct grants with the configured entries and sets
> ownership. Provider-managed behavior still applies: the provider auto-adds
> the applying caller as `CAN_MANAGE` on cluster and warehouse update/delete and
> may reject lowering the caller's own management; reads hide inherited rights,
> `admins` entries and an unconfigured caller. External changes are reverted on
> the next apply. Deleting the resource removes direct grants and attempts to
> reset ownership to the object creator (for jobs/warehouses), not to the
> previous owner.

## One writer, one target

- Each target (`JOB`, `CLUSTER`, `SQL_WAREHOUSE` + `object_id`) may appear only
  once in the map (type case-insensitive, ID case-folded). Across module calls
  the one-writer invariant is yours: two owners fight on every apply.
- `object_id` is a **canonical bare ID**, never a provider path:
  - `JOB`: digits only, no redundant leading zeros (e.g. `12345`, not
    `/jobs/12345`).
  - `CLUSTER` and `SQL_WAREHOUSE`: `^[A-Za-z0-9_-]+$` (no `/`, whitespace,
    path prefixes or aliases). SQL warehouse IDs are the bare warehouse ID;
    the provider state ID is canonical `/sql/warehouses/<id>`, while legacy
    `/warehouses/<id>` aliases the same target. Never manage the same warehouse
    under both aliases or multiple addresses.
- Inventory the actual ACL, creator, current owner, applying caller, target and
  all Terraform roots managing the object before adopting or importing;
  importing an ACL that filters to empty can clear the provider ID. Keep map
  keys and addresses stable: moving a target to a new key can let the old
  address delete/reset access after the new address writes it; do not rely on a
  delete-first ordering. Migrate with a deliberate state move, not
  remove/re-add.

## Ownership rules

- `JOB` and `SQL_WAREHOUSE` targets **require exactly one explicit `IS_OWNER`
  entry** using a `USER` or `SERVICE_PRINCIPAL` selector (never `GROUP`). This
  prevents the provider from injecting the applying principal as the new owner
  when no owner is specified. `IS_OWNER` is an assignment, not an assertion:
  naming a different principal transfers ownership.
- `CLUSTER` targets have no `IS_OWNER` level; setting one is rejected.
- The `admins` group cannot be configured (the provider rejects it).
- One entry per normalized principal kind + case-folded trimmed principal per
  target, even with different levels.

## Provider behavior to account for

- The provider auto-adds the applying caller as `CAN_MANAGE` on cluster and
  warehouse update/delete if missing, and rejects explicitly lowering the
  caller's own management level. Keep the caller able to manage the target;
  reads hide inherited rights, `admins` entries and an unconfigured caller.
- `permission_level` inputs are normalized to uppercase. Valid levels by
  target:

| Target | Allowed levels |
|---|---|
| `JOB` | `CAN_VIEW`, `CAN_MANAGE_RUN`, `CAN_MANAGE`, `IS_OWNER` |
| `CLUSTER` | `CAN_ATTACH_TO`, `CAN_RESTART`, `CAN_MANAGE` |
| `SQL_WAREHOUSE` | `CAN_USE`, `CAN_MONITOR`, `CAN_MANAGE`, `CAN_VIEW`, `IS_OWNER` |

- `service_principal_name` takes the service principal **application ID**
  (UUID), not the SCIM ID or display name. `user_name` takes the email;
  `group_name` takes the group display name.
- Deleting or removing an entry resets access; it does not restore the prior
  ACL. Deleting a job/warehouse permission resource attempts to reset ownership
  to the object creator.
- `databricks_permissions` has one resource per target and reads filter
  entries; mocks cannot verify provider write validation, read filtering or
  ownership injection. The module's validations mirror the provider contract
  at the floor above.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `permissions` | `map(object)` | `{}` | Permission targets keyed by an arbitrary stable ID. |

Plan-time validation: map keys are non-empty; `object_type` is `JOB`,
`CLUSTER` or `SQL_WAREHOUSE` (case-insensitive); `object_id` is a canonical
bare ID as above; duplicate effective targets are rejected; `access_controls`
is non-empty with non-empty child keys; each ACL sets `principal_type`
(`USER`/`GROUP`/`SERVICE_PRINCIPAL`), a non-blank `principal` and a
permission level valid for the target; `IS_OWNER` is allowed only for
`JOB`/`SQL_WAREHOUSE`, only with a user or service principal, and exactly one
is required for those targets; `admins` is rejected; duplicate principals per
target are rejected.

### `permissions` object

| Attribute | Type | Description |
|---|---|---|
| `object_type` | `string` | `JOB`, `CLUSTER` or `SQL_WAREHOUSE` (case-insensitive). |
| `object_id` | `string` | Canonical bare target ID. |
| `access_controls` | `map(object)` | ACL entries keyed by arbitrary stable child IDs. |

`access_controls` entry:

| Attribute | Type | Description |
|---|---|---|
| `principal_type` | `string` | `USER`, `GROUP` or `SERVICE_PRINCIPAL`. |
| `principal` | `string` | Email, group display name, or service principal application ID (UUID). |
| `permission_level` | `string` | Level valid for the target type (case-insensitive, uppercased). |

## Outputs

| Name | Description |
|---|---|
| `permission_ids` | Map of key => provider ID (canonical import path `/jobs/<id>`, `/clusters/<id>` or `/sql/warehouses/<id>`). Identifiers for import only; never pass back as `object_id`. |

## Example

```hcl
permissions = {
  "etl-job" = {
    object_type = "JOB"
    object_id   = "12345"
    access_controls = {
      "owner" = {
        principal_type   = "SERVICE_PRINCIPAL"
        principal        = "11111111-2222-3333-4444-555555555555"
        permission_level = "IS_OWNER"
      }
      "engineers" = {
        principal_type   = "GROUP"
        principal        = "example-engineers"
        permission_level = "CAN_MANAGE_RUN"
      }
    }
  }
  "shared-cluster" = {
    object_type = "CLUSTER"
    object_id   = "0123-456789-abcdef"
    access_controls = {
      "analysts" = {
        principal_type   = "GROUP"
        principal        = "example-analysts"
        permission_level = "CAN_ATTACH_TO"
      }
    }
  }
  "reporting-warehouse" = {
    object_type = "SQL_WAREHOUSE"
    object_id   = "abcdef1234567890"
    access_controls = {
      "owner" = {
        principal_type   = "USER"
        principal        = "owner@example.com"
        permission_level = "IS_OWNER"
      }
      "analysts" = {
        principal_type   = "GROUP"
        principal        = "example-analysts"
        permission_level = "CAN_USE"
      }
    }
  }
}
```

## Import

| Target | Import ID |
|---|---|
| `JOB` | `/jobs/<id>` |
| `CLUSTER` | `/clusters/<id>` |
| `SQL_WAREHOUSE` | `/sql/warehouses/<id>` (legacy `/warehouses/<id>` aliases the same target) |

```shell
terraform import 'databricks_permissions.this["etl-job"]' '/jobs/12345'
```

## Notes

- Permission map keys (which drive `for_each` instance keys) must be known at
  plan time; explicit null entries are outside the contract and rejected.
  Target IDs and principal values may be unknown values from computed resources
  and are forwarded as-is; resolve them by apply.
- Map keys must be stable; see the one-writer/stable-address cautions above for
  both this module and `databricks/secret-scope`.
- The provider does not accept group owners for jobs/warehouses; the module
  rejects them at plan time.
