# snowflake/masking-policy

Map-keyed module for Snowflake masking policies inside existing schemas. Each
entry creates one `snowflake_masking_policy`.

Requires the `snowflake` provider (`snowflakedb/snowflake`, Terraform-only —
OpenTofu is not tested against it) version 2.0.0 or newer; configure it at the
consumer unit level. `VECTOR` and structured `ARRAY`/`OBJECT`/`MAP` argument
types require provider >= 2.24.0 (older providers created them but could not
read the signature back or rejected the syntax).

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `masking_policies` | `map(object)` | `{}` | Map of masking policies keyed by an arbitrary unique ID. |

Plan-time validation: `database`, `schema`, `name` are non-empty and contain
none of `"`, `|`, `.`; `(database, schema, name)` triples are unique
case-insensitively; `argument` is non-empty with unique argument names
(case-insensitive) and non-blank types; `body` and `return_data_type` are
non-blank.

`argument` is a **list**, not a map: argument order is the policy signature
(the first argument's type is the masked column type), so order is
load-bearing. This matches the ordered `columns` list in `snowflake/table`.

### `masking_policies` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `database`, `schema`, `name` | `string` | — | Schema-object identifiers. |
| `argument` | `list(object)` | — | Ordered list of `{ name, type }` arguments (at least one). |
| `body` | `string` | — | SQL expression transforming the data (e.g. `case when current_role() in ('ROLE_A') then ARG1 else '******' end`). |
| `return_data_type` | `string` | — | Return type; must match the first argument's type (checked by Snowflake). |
| `exempt_other_policies` | `bool` | `null` | Whether a row access policy or conditional masking policy may reference a column already masked by this policy. Tri-state: unset uses Snowflake default. |
| `comment` | `string` | `null` | Free-form description. |

## Outputs

| Name | Description |
|---|---|
| `masking_policy_fully_qualified_names` | Map of key => fully qualified name (quoted form). Use in `snowflake/table`'s `masking_policy`, `snowflake/tag`'s `masking_policies`, grants, and policy attachments. |
| `masking_policy_ids` | Map of key => Terraform provider ID (quoted FQN, used for imports). |

## Example

```hcl
masking_policies = {
  "pii_email" = {
    database    = "DB_ANALYTICS"
    schema      = "GOVERNANCE"
    name        = "MASK_PII_EMAIL"
    argument = [
      { name = "EMAIL", type = "VARCHAR" },
    ]
    body             = "case when current_role() in ('ROLE_PII_READER') then EMAIL else '***@***.***' end"
    return_data_type = "VARCHAR"
  }
  "pii_amount" = {
    database    = "DB_ANALYTICS"
    schema      = "GOVERNANCE"
    name        = "MASK_PII_AMOUNT"
    argument = [
      { name = "AMOUNT", type = "NUMBER" },
      { name = "REGION", type = "VARCHAR" },
    ]
    body             = "case when REGION = 'EU' then 0 else AMOUNT end"
    return_data_type = "NUMBER"
    exempt_other_policies = true
  }
}
```

## Notes

- `body` and `describe_output.body` are **not marked sensitive** by the
  provider; avoid embedding secrets or regulated data in the expression, and
  restrict access to plan/state/logs.
- Changing `argument`, `return_data_type`, `exempt_other_policies`,
  `database`, or `schema` forces replacement (provider behavior). `body` and
  `comment` update in place. A masking policy cannot be dropped while assigned
  to a column — unassign it first; the provider does not unassign automatically.
- Argument/return data-type syntax is validated by the provider
  (`IsDataTypeValid`); the requirement that `return_data_type` match the first
  argument type and that the policy expression return that type is enforced by
  Snowflake at apply.
- Dropping/replacing a policy referenced by `snowflake/table` columns fails
  until the column reference is removed; plan the replacement order accordingly.

## Import

```shell
terraform import 'snowflake_masking_policy.masking_policy["pii_email"]' '"DB_ANALYTICS"."GOVERNANCE"."MASK_PII_EMAIL"'
```
