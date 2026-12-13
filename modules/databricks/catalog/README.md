# databricks/catalog

Map-keyed module for Unity Catalog catalogs and their nested schemas. Each
entry in `catalogs` creates one `databricks_catalog`; each entry in a
catalog's `schemas` map creates one `databricks_schema` in that catalog.

Requires the `databricks` provider (`databricks/databricks`) version 1.92.0 or
newer: that is the verified floor where the provider marks the catalog
`storage_location` schema field read-only; the catalog/schema features
themselves need 1.40.0. This resource family works with a **workspace-level
provider only**; configure it at the consumer unit.

## Destroy semantics

- Removing a catalog entry destroys its managed schema resources first, then
  the catalog.
- With `force_destroy = false` (default) the API refuses to delete a catalog
  or schema that still contains objects. `force_destroy = true` deletes the
  contents; that is irreversible.
- A catalog-level `force_destroy` does not cascade into the nested schemas'
  own destroy step. Set it on the schema entry when the schema holds objects.
- A failed create can leave the catalog name occupied. Clean up before
  retrying.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `catalogs` | `map(object)` | `{}` | Catalogs keyed by an arbitrary unique ID, with nested schemas. |

Plan-time validation: catalog and schema map keys are non-empty and must not
contain `/` (the output-key separator); catalog names are non-empty and unique
case-insensitively; schema names are non-empty and unique within each catalog;
`isolation_mode` is `ISOLATED` or `OPEN`; `enable_predictive_optimization` is
`ENABLE`, `DISABLE` or `INHERIT` at both levels; `storage_root` and `owner` are
non-blank when set.

### `catalogs` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Catalog name. Required, non-empty, unique case-insensitively. The provider updates by the existing ID and does not wire a rename; treat renames as a manual migration. |
| `comment` | `string` | `null` | Free-form description. |
| `storage_root` | `string` | `null` | Managed location for the catalog. Required when the metastore has no root. Needs a storage credential or external location prepared outside this module. Changing it forces replacement. |
| `owner` | `string` | `null` | Catalog owner (user, group or service principal). |
| `isolation_mode` | `string` | `null` | `ISOLATED` or `OPEN` (case-insensitive). `ISOLATED` initially allows access from the current workspace only. |
| `enable_predictive_optimization` | `string` | `null` | `ENABLE`, `DISABLE` or `INHERIT` (case-insensitive). |
| `force_destroy` | `bool` | `false` | Delete the catalog and its contents on destroy. |
| `properties` | `map(string)` | `{}` | Extensible catalog properties. |
| `schemas` | `map(object)` | `{}` | Schemas keyed by an arbitrary unique ID. |

### `schemas` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Schema name. Required, unique within the catalog. Immutable. |
| `comment` | `string` | `null` | Free-form description. |
| `storage_root` | `string` | `null` | Schema-level managed location. Defaults to the catalog root. Changing it forces replacement. |
| `owner` | `string` | `null` | Schema owner. |
| `enable_predictive_optimization` | `string` | `null` | `ENABLE`, `DISABLE` or `INHERIT`. |
| `force_destroy` | `bool` | `false` | Delete the schema and its contents on destroy. |
| `properties` | `map(string)` | `{}` | Extensible schema properties. |

## Outputs

| Name | Description |
|---|---|
| `catalog_ids` | Map of catalog key => provider ID (the name). |
| `catalog_metastore_ids` | Map of catalog key => parent metastore ID. |
| `catalog_storage_locations` | Map of catalog key => effective managed storage location. |
| `schema_ids` | Map of `<catalog_key>/<schema_key>` => `<catalog>.<schema>` provider ID. |

## Example

```hcl
catalogs = {
  "analytics" = {
    name           = "analytics"
    comment        = "managed by terraform"
    isolation_mode = "ISOLATED"
    properties     = { purpose = "analytics" }

    schemas = {
      "raw" = {
        name    = "raw"
        comment = "landing zone"
      }
      "curated" = {
        name                           = "curated"
        enable_predictive_optimization = "ENABLE"
      }
    }
  }
}
```

## Import

| Resource | ID |
|---|---|
| `databricks_catalog` | `<name>` |
| `databricks_schema` | `<catalog_name>.<name>` |

## Notes

- A catalog `storage_root` requires a storage credential or external location.
  If the metastore has no `storage_root`, every catalog in it must carry one.
- The provider removes the auto-created `default` schema during catalog
  creation. Declaring a schema named `default` here is allowed — it is created
  after the catalog — but adopt it carefully when importing.
- A catalog is addressed by name. The provider does not mark catalog `name` as
  force-new and suppresses case-only differences; renaming is not a supported
  API operation, so plan a manual migration instead of expecting replacement.
  Schema `name` changes do force replacement.
- Not in this module: Delta Sharing catalogs (`provider_name`, `share_name`),
  foreign catalogs (`connection_name`, `options`), `secret_storage`, and
  `browse_only`.
- Map keys must be known at plan time. Explicit null map keys or schema
  elements are outside the contract and surface as conversion errors.
