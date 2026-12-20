# databricks/volume

Map-keyed module for Unity Catalog volumes (`databricks_volume`). Each entry in
`volumes` creates one managed or external volume inside an existing catalog and
schema. Wire parent names from `databricks/catalog` (or its inputs) and, for
external volumes, a storage location inside an existing external location.

Requires the `databricks` provider (`databricks/databricks`) version 1.37.0 or
newer: the computed `volume_path` attribute used in outputs landed in that
release. This resource works with a **workspace-level provider only**.

## Destroy semantics

- Removing a volume entry deletes the Unity Catalog volume object. Verify
  volume contents first: the provider has no `force_destroy` guard, and data in
  managed volumes is managed by Unity Catalog. Files in an external location
  are subject to the cloud storage lifecycle, not Terraform.
- Changing `catalog_name`, `schema_name`, `volume_type` or `storage_location`
  forces replacement of the volume. Changing `name` renames the volume in place
  and updates its provider ID and `volume_path`.
- Updating `comment`, `owner` or `name` uses the Unity Catalog volume update
  API. Owner changes roll back on failure.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `volumes` | `map(object)` | `{}` | Volumes keyed by an arbitrary unique ID. |

Plan-time validation: map keys, `name`, `catalog_name` and `schema_name` are
non-empty; `name`, `catalog_name` and `schema_name` must not contain `.`;
volume full names are unique case-insensitively; `volume_type` is `MANAGED` or
`EXTERNAL` (case-insensitive); EXTERNAL requires a non-blank
`storage_location` and MANAGED forbids it; `owner` is non-blank when set.

### `volumes` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Volume name. Renames in place; must not contain `.`. |
| `catalog_name` | `string` | — | Parent catalog name. Immutable. |
| `schema_name` | `string` | — | Parent schema name relative to the catalog. Immutable. |
| `volume_type` | `string` | — | `MANAGED` or `EXTERNAL` (case-insensitive). Immutable. |
| `storage_location` | `string` | `null` | External volume URL inside an existing external location. Required for EXTERNAL, forbidden for MANAGED, immutable. |
| `owner` | `string` | `null` | Volume owner (user, group or service principal). |
| `comment` | `string` | `null` | Free-form description. |

`name`, `catalog_name` and `schema_name` must not contain `.`: the provider
builds its ID as `catalog.schema.volume` and parses it by splitting on dots, so
a dotted component breaks in-place updates and imports.

## Outputs

| Name | Description |
|---|---|
| `volume_ids` | Map of volume key => provider ID (`<catalog>.<schema>.<name>`). |
| `volume_paths` | Map of volume key => Unity Catalog path (`/Volumes/<catalog>/<schema>/<name>`). |

## Example

```hcl
volumes = {
  "raw-files" = {
    name         = "raw_files"
    catalog_name = "analytics"
    schema_name  = "raw"
    volume_type  = "MANAGED"
    comment      = "landing files"
  }
  "curated-files" = {
    name             = "curated_files"
    catalog_name     = "analytics"
    schema_name      = "curated"
    volume_type      = "EXTERNAL"
    storage_location = "s3://example-bucket/curated"
  }
}
```

## Import

| Resource | ID |
|---|---|
| `databricks_volume` | `<catalog_name>.<schema_name>.<name>` |

## Notes

- The catalog and schema are not created or checked here. They must exist
  before the volume is created; creation fails at apply otherwise.
- An EXTERNAL volume's `storage_location` must be inside an existing external
  location (see `databricks/external-location`). A MANAGED volume uses the
  containing schema/catalog default storage and must not set a location.
- The provider `provider_config` block is not exposed; configure the provider
  at the consumer unit.
- Map keys must be known at plan time. Explicit null map elements are outside
  the contract and surface as conversion errors.
