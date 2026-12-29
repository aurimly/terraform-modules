# snowflake/row-access-policy

Map-keyed module for Snowflake row access policies inside existing schemas.
Each entry creates one `snowflake_row_access_policy`.

Requires the `snowflake` provider (`snowflakedb/snowflake`, Terraform-only —
OpenTofu is not tested against it) version 2.0.0 or newer; configure it at the
consumer unit level. `VECTOR` and structured `ARRAY`/`OBJECT`/`MAP` argument
types require provider >= 2.24.0.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `row_access_policies` | `map(object)` | `{}` | Map of row access policies keyed by an arbitrary unique ID. |

Plan-time validation: `database`, `schema`, `name` are non-empty and contain
none of `"`, `|`, `.`; `(database, schema, name)` triples are unique
case-insensitively; `argument` is non-empty with unique argument names
(case-insensitive) and non-blank types; `body` is non-blank.

`argument` is a **list**, not a map: argument order is the policy signature,
so order is load-bearing (same deliberate deviation as `snowflake/table`'s
`columns`).

### `row_access_policies` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `database`, `schema`, `name` | `string` | — | Schema-object identifiers. |
| `argument` | `list(object)` | — | Ordered list of `{ name, type }` arguments (at least one). |
| `body` | `string` | — | Boolean-valued SQL expression selecting visible rows, e.g. `case when current_role() in ('ANALYST') then true else false end`. |
| `comment` | `string` | `null` | Free-form description. |

## Outputs

| Name | Description |
|---|---|
| `row_access_policy_fully_qualified_names` | Map of key => fully qualified name (quoted form). Use in table/view row access policy references and grants. |
| `row_access_policy_ids` | Map of key => Terraform provider ID (quoted FQN, used for imports). |

## Example

```hcl
row_access_policies = {
  "region_scope" = {
    database = "DB_ANALYTICS"
    schema   = "GOVERNANCE"
    name     = "RAP_REGION_SCOPE"
    argument = [
      { name = "REGION", type = "VARCHAR" },
    ]
    body    = "case when current_role() in ('ROLE_GLOBAL_READER') then true else REGION = current_region() end"
    comment = "Restrict rows to the caller's region unless global reader"
  }
}
```

## Notes

- `body` and `describe_output.body` are **not marked sensitive** by the
  provider; keep sensitive data out of the expression and protect
  plan/state/log access.
- Changing `argument` (names or types), `database`, or `schema` forces
  replacement; `body` and `comment` update in place. A row access policy
  cannot be dropped while assigned to a table or view — unassign it first; the
  provider does not unassign automatically.
- Argument data-type syntax is validated by the provider (`IsDataTypeValid`);
  expression validity and role/session semantics are enforced by Snowflake at
  apply.

## Import

```shell
terraform import 'snowflake_row_access_policy.row_access_policy["region_scope"]' '"DB_ANALYTICS"."GOVERNANCE"."RAP_REGION_SCOPE"'
```
