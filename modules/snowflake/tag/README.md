# snowflake/tag

Map-keyed module for Snowflake tags and tag associations. Each `tags` entry
creates one `snowflake_tag`; each `tag_associations` entry creates one
`snowflake_tag_association`.

Requires the `snowflake` provider (`snowflakedb/snowflake`, Terraform-only —
OpenTofu is not tested against it) version 2.23.0 or newer: this floor avoids
the v2.15.0 Standard-account NULL `propagate` refresh crash (fixed in 2.16.0),
provides `on_conflict` readback (2.17.0 / BCR-2291), and includes the object-type
handling before the 2.23 line (allowlist removal and AGENT readback fixes).
Configure the provider at the consumer unit level. `snowflake_tag` requires a
warehouse for `tag_references` (set `DEFAULT_WAREHOUSE` for the user or a
warehouse in the provider config).

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `tags` | `map(object)` | `{}` | Map of tags keyed by an arbitrary unique ID. |
| `tag_associations` | `map(object)` | `{}` | Map of tag associations keyed by an arbitrary unique ID. |

Plan-time validation: identifiers are non-empty and contain none of `"`, `|`,
`.`; tag `(database, schema, name)` triples are unique case-insensitively;
`ordered_allowed_values`, when set, is non-empty (empty strings inside the list
are valid values); `no_allowed_values` if set must be `true` and conflicts with
`ordered_allowed_values`; `propagate` is one of `NONE`, `ON_DEPENDENCY`,
`ON_DATA_MOVEMENT`, `ON_DEPENDENCY_AND_DATA_MOVEMENT` (case-insensitive);
`on_conflict` requires `propagate`, sets exactly one of
`allowed_values_sequence = true` (requires `ordered_allowed_values`) or a
non-blank `custom_value`; `masking_policies` has no blank entries; tag
associations set exactly one of `tag_key`/`tag_id` (key must exist), non-blank
`object_type`, non-empty non-blank `object_identifiers`, `tag_value` without
`|`, unique normalized `(tag identity, tag_value, effective object_type)`
tuples, and no object identifier under the same tag/effective type across
entries with different values (object-type aliases `VIEW`/`TABLE`/etc. are
normalized per provider behavior).

### `tags` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `database`, `schema`, `name` | `string` | — | Schema-object identifiers. |
| `comment` | `string` | `null` | Free-form description. |
| `ordered_allowed_values` | `list(string)` | `null` | Ordered allowed values — order is significant for `on_conflict.allowed_values_sequence` (empty strings are valid values). Replaces deprecated unordered `allowed_values`. |
| `no_allowed_values` | `bool` | `null` | Explicitly disallow any value. Must be `true` when set; requires `experimental_features_enabled = ["TAGS_ALLOW_EMPTY_ALLOWED_VALUES"]` at the provider or create fails. |
| `propagate` | `string` | `null` | `NONE`, `ON_DEPENDENCY`, `ON_DATA_MOVEMENT`, or `ON_DEPENDENCY_AND_DATA_MOVEMENT`. |
| `on_conflict` | `object` | `null` | `{ allowed_values_sequence, custom_value }` — exactly one branch; requires `propagate`. |
| `masking_policies` | `list(string)` | `null` | Masking policy names attached to the tag (one per data type). |

### `tag_associations` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `tag_key` / `tag_id` | `string` | — | Exactly one: an in-module tag key (resolves to `.fully_qualified_name`) or an external tag identifier. |
| `object_type` | `string` | — | Snowflake object type (e.g. `TABLE`, `VIEW`, `COLUMN`, `DATABASE`, `WAREHOUSE`, `USER`). |
| `object_identifiers` | `list(string)` | — | Object identifiers to tag (non-empty). |
| `tag_value` | `string` | — | Tag value; must not contain `\|`. |
| `skip_validation` | `bool` | `true` | Passed to the provider; skipped validation does not skip the post-create read. |

## Outputs

| Name | Description |
|---|---|
| `tag_fully_qualified_names` | Map of key => quoted FQN. |
| `tag_ids` | Map of key => Terraform provider ID. |
| `tag_association_ids` | Map of association key => provider ID (`"db"."schema"."tag"\|TAG_VALUE\|OBJECT_TYPE`). |

## Example

```hcl
tags = {
  "cost_center" = {
    database               = "DB_ANALYTICS"
    schema                 = "GOVERNANCE"
    name                   = "TAG_COST_CENTER"
    ordered_allowed_values = ["finance", "engineering", ""]
    propagate              = "ON_DEPENDENCY"
    on_conflict = {
      custom_value = "engineering"
    }
    comment = "Cost center tag"
  }
  "pii" = {
    database         = "DB_ANALYTICS"
    schema           = "GOVERNANCE"
    name             = "TAG_PII"
    masking_policies = ["DB_ANALYTICS.GOVERNANCE.MASK_PII_EMAIL"]
  }
}

tag_associations = {
  "raw_orders_table" = {
    tag_key            = "pii"
    object_type        = "TABLE"
    object_identifiers = ["\"DB_ANALYTICS\".\"RAW\".\"ORDERS\""]
    tag_value          = "true"
  }
  "raw_orders_email_column" = {
    tag_key            = "pii"
    object_type        = "COLUMN"
    object_identifiers = ["\"DB_ANALYTICS\".\"RAW\".\"ORDERS\".\"EMAIL\""]
    tag_value          = "true"
  }
}
```

## Notes

- **Experiment-dependent tag behavior.** `no_allowed_values = true` errors at
  create unless `TAGS_ALLOW_EMPTY_ALLOWED_VALUES` is in the provider's
  `experimental_features_enabled`. The meaning of removing/omitting a
  populated `ordered_allowed_values` differs with the experiment (blocks all
  values without it; permits any value with it) — never flip the experiment on
  an existing tag; an empty list is rejected by this module rather than used
  as a sentinel. `on_conflict` readback requires BCR-2291 on the account;
  without it the provider leaves state unchanged (no drift detection).
- **Tag creation/attachment is not proof of protection.** The provider records
  the tag ID before attaching `masking_policies`; attachment failures and
  `no_allowed_values` temporary allowed-value add/drop failures surface as
  **warnings** only (readback distinguishes the state). Replacement unsets old
  masking policies before setting new ones, so a failure can leave an unmasked
  interval or gap. Verify tag/column state in Snowflake after apply; a
  successful apply with outputs is not evidence of enforcement. A tag supports
  one masking policy per data type.
- **Tag association ownership.** The provider identifier tuple is
  `(tag_id, tag_value, object_type)` and provider normalizes `VIEW`,
  `MATERIALIZED VIEW`, `EXTERNAL TABLE`, `EVENT TABLE`, `INTERACTIVE TABLE` to
  `TABLE` for tag DDL (and `EXTERNAL FUNCTION` to `FUNCTION`, etc.). The module
  normalizes these aliases for conflict checks. Use one association entry per
  tag value/object-type group; moving an object between values requires
  removing it from the old entry, applying, then adding to the new entry (two
  applies). `skip_validation = false` runs the optional post-SET `GET_TAG`
  validation retry; the provider still reads back regardless (SET runs first).
  Tag association import sets only the three ID components and
  does not populate `object_identifiers`; Read iterates already-known
  identifiers, so import is not safe for adoption unless identifiers are
  supplied. Provider versions below the 2.23 floor may not read newer object
  types; the floor covers the allowlist/AGENT behavior.
- `on_conflict` is only read back when BCR-2291 is enabled; otherwise external
  changes are not detected. Tag `propagate` is `null` on Standard accounts in
  the underlying SHOW output (fixed from the 2.15 crash by the floor).
- Tag identity and object identifiers are normalized (trim, strip quotes,
  case-fold) only for module conflict validation; `tag_value` is compared
  literally. The provider/Snowflake still validate actual object existence and
  type membership at apply.

## Import

```shell
terraform import 'snowflake_tag.tag["pii"]' '"DB_ANALYTICS"."GOVERNANCE"."TAG_PII"'
terraform import 'snowflake_tag_association.association["raw_orders_table"]' '"DB_ANALYTICS"."GOVERNANCE"."TAG_PII"|true|TABLE'
```
