# databricks/grants

Map-keyed module for **authoritative** Unity Catalog grants. Each entry
creates one `databricks_grants` resource for exactly one securable.

> `databricks_grants` is authoritative for its securable: applying it
> **overwrites** every existing grant on that object and revokes principals
> omitted from the configuration. Changes made outside Terraform are reset on
> the next apply.

Requires the `databricks` provider (`databricks/databricks`) version 1.40.0 or
newer. Grants use a workspace-level provider (any valid workspace in the
metastore); configure it at the consumer unit.

## One owner per target

Because each resource is authoritative, two entries in the same map (or two
module calls) that target the same securable will fight: each apply removes the
other's principals, and deleting either can leave the target with no grants.
The module rejects duplicate effective targets inside one map — including
`MODEL` and `FUNCTION` entries with the same full name, which share the
function API target. Across module calls the invariant is yours to keep: one
call owns each securable.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `grants` | `map(object)` | `{}` | Grant sets keyed by an arbitrary unique ID. |

Plan-time validation: map keys are non-empty; `securable_type` is one of the
supported types (case-insensitive); `securable` is non-blank; `principals` has
at least one entry; each principal has at least one non-blank privilege;
principals are unique case-insensitively (the provider lowercases them for set
hashing); privileges are unique after normalization (uppercase, spaces replaced
with underscores); and no two entries target the same effective securable.

### `grants` object

| Attribute | Type | Description |
|---|---|---|
| `securable_type` | `string` | `METASTORE`, `CATALOG`, `SCHEMA`, `TABLE`, `VOLUME`, `EXTERNAL_LOCATION`, `STORAGE_CREDENTIAL`, `SHARE`, `RECIPIENT`, `FUNCTION` or `MODEL` (case-insensitive). |
| `securable` | `string` | Securable name, full name or metastore ID, matching the type. |
| `principals` | `map(list(string))` | Map keyed by principal (user, group or service principal application ID); value is the privilege list. |

Supported type and expected identifier:

| Type | Identifier |
|---|---|
| `METASTORE` | Metastore ID. |
| `CATALOG` | Catalog name. |
| `SCHEMA` | `catalog.schema`. |
| `TABLE` | `catalog.schema.table` (views use `TABLE`). |
| `VOLUME` | `catalog.schema.volume`. |
| `EXTERNAL_LOCATION` | External location name. |
| `STORAGE_CREDENTIAL` | Storage credential name. |
| `SHARE` | Share name. |
| `RECIPIENT` | Recipient name. |
| `FUNCTION` | `catalog.schema.function`. |
| `MODEL` | `catalog.schema.model`; the provider maps it to the function API target. |

Newer securables (`credential`, `secret`, `pipeline`, `foreign_connection`,
`model_service`, `model_provider_service`, `mcp_service`) are not exposed.

## Outputs

| Name | Description |
|---|---|
| `grant_ids` | Map of grant key => provider ID (field name + securable). |
| `grant_import_ids` | Map of grant key => lowercase import ID, e.g. `catalog/finance` (only the type is lowercased; the securable name is preserved). |
| `grant_targets` | Map of grant key => `{ type, securable }` as configured. |

## Privilege rules

- Privileges use underscores, not spaces: `CREATE_TABLE`, not
  `CREATE TABLE`. See the Databricks privilege list for the valid set per
  securable type; the module does not pin that list because it changes.
- If the identity applying grants has `MANAGE`, include `MANAGE` in its
  privilege list. Otherwise the authoritative write removes it.

## Example

```hcl
grants = {
  "catalog-readers" = {
    securable_type = "CATALOG"
    securable      = "analytics"
    principals = {
      "data-analysts" = ["USE_CATALOG", "USE_SCHEMA", "SELECT"]
      "data-engineers" = ["USE_CATALOG", "USE_SCHEMA", "CREATE_SCHEMA", "CREATE_TABLE", "MODIFY"]
    }
  }

  "schema-raw" = {
    securable_type = "SCHEMA"
    securable      = "analytics.raw"
    principals = {
      "data-engineers" = ["USE_SCHEMA", "CREATE_TABLE", "MODIFY"]
    }
  }
}
```

## Import

The provider ID is `<securable_type>/<name>` with the type lowercased and the
name as configured, matching `grant_import_ids`:

```shell
terraform import 'databricks_grants.this["catalog-readers"]' 'catalog/analytics'
```

## Notes

- Grants inherit downward from catalog to schema to table/volume. Grant at the
  highest level that matches the access model instead of repeating per table.
- Removing a principal from `principals` revokes its grants on that securable
  at the next apply.
- Map keys must be known at plan; explicit null elements are outside the
  contract. Cross-call ownership of a securable is not enforceable.
