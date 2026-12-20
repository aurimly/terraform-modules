# databricks/connection

Map-keyed module for Unity Catalog Lakehouse Federation connections
(`databricks_connection`). Each entry in `connections` creates one
metastore-level connection, or a schema-level connection when `parent` is set.
Use it with foreign catalogs or direct queries against external databases and
services.

Requires the `databricks` provider (`databricks/databricks`) version 1.143.0 or
newer: schema-level `parent` landed in 1.136.0 and write-only
`options_wo`/`options_wo_version` plus `environment_settings` are present in
1.143.0. The module declares `required_version = ">= 1.11.0"` because
`options_wo` is a write-only argument. This resource works with a
**workspace-level provider only**.

## Destroy semantics

- Removing a connection entry deletes the connection. There is no
  `force_destroy` flag on this resource; foreign catalogs and queries using it
  must be removed first.
- Changing `connection_type`, `parent`, `comment`, `properties` or `read_only`
  forces replacement of the connection.
- Changing `name` is not applied by the provider update path. Renaming is not
  supported in place; plan a replacement or manual migration.
- `options`, `owner` and `environment_settings` update in place. Owner updates
  roll back on failure.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `connections` | `map(object)` | `{}` | Connections keyed by an arbitrary unique ID. |

Plan-time validation: map keys, `name`, `connection_type` and option/property
keys are non-empty; `owner` is non-blank when set; `parent` matches
`schemas/{catalog}.{schema}`; effective full names are unique
case-insensitively (metastore-level names share one namespace, schema-level
names share their parent schema); each connection has option keys in `options`
or `options_wo`; `options_wo` is a JSON object of non-empty string keys and
values, requires `options_wo_version >= 1` (whole number), and cannot overlap a
key in `options`; `environment_settings` fields are non-blank when set.

### `connections` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Connection name. Renaming is not supported in place by the provider. |
| `connection_type` | `string` | — | Provider/API connection type, uppercased by the module (examples: `MYSQL`, `POSTGRESQL`, `BIGQUERY`, `REDSHIFT`, `SNOWFLAKE`, `SQLSERVER`, `HTTP`, `HIVE_METASTORE`, `KAFKA`, `SFTP`). Not pinned to an enum because provider docs and SDK lists evolve. |
| `parent` | `string` | `null` | Optional schema-level parent in the form `schemas/{catalog}.{schema}`. Omitted means metastore-level. Immutable. |
| `comment` | `string` | `null` | Free-form description. Immutable. |
| `properties` | `map(string)` | `{}` | Extensible connection properties. Immutable. |
| `read_only` | `bool` | `null` | Forwarded to the API, which currently ignores it (all connections are read-only). Immutable. |
| `owner` | `string` | `null` | Connection owner (user, group or service principal). |
| `options` | `map(string)` | `null` | Non-secret and secret options as a map. Marked sensitive by the provider but **stored in state**; prefer `options_wo` for credentials. Values may use UC secret references like `{{secrets/<catalog>.<schema>.<secret>}}`. |
| `options_wo` | `string` | `null` | Write-only JSON-encoded map of credential options (use `jsonencode({...})`); merged into options at create/update and never stored in state. Requires a write-only-capable core and `options_wo_version`. |
| `options_wo_version` | `number` | `null` | Version marker for `options_wo`, whole number `>= 1`. Increment to apply a changed `options_wo`. |
| `environment_settings` | `object` | `null` | Optional connection environment settings block; see below. |

### `environment_settings` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `environment_version` | `string` | `null` | Connection environment version. |
| `java_dependencies` | `list(string)` | `null` | Java dependency coordinates. |

`options` and `options_wo` keys are merged; a key may not appear in both.
`options_wo` accepts only credential keys the provider recognizes (`user`,
`password`, `personalAccessToken`, `access_token`, `client_secret`,
`pem_private_key`, `pem_key_passphrase`, `OAuthPvtKey`,
`GoogleServiceAccountKeyJson`, `bearer_token`, `ssl_keystore_key`,
`ssl_key_password`, `schema_registry_api_secret`, plus keys ending in
`password`, `passphrase`, `secret`, `token`, `api_key`, `private_key`,
`ssl_key`, `keystore_key`, `certificate`, `certificates` or
`certificate_chain`; matching is case-insensitive, and
`trustServerCertificate` / `trust_server_certificate` are explicit exceptions
that belong in `options`). Other settings such as `host` or `token_endpoint`
belong in `options`. The provider validates the allowed key set at plan time;
the module validates the JSON shape, version pairing and overlap.

## Outputs

| Name | Description |
|---|---|
| `connection_ids` | Map of connection key => provider ID (`<metastore_id>\|<full_name>`). |
| `connection_full_names` | Map of connection key => full name (`<name>` for metastore-level, `<catalog>.<schema>.<name>` for schema-level). |
| `connection_unique_ids` | Map of connection key => Databricks unique connection ID. |
| `connection_urls` | Map of connection key => URL derived by the API from the configured options. |

## Example

```hcl
connections = {
  "mysql" = {
    name            = "example_mysql"
    connection_type = "MYSQL"
    comment         = "managed by terraform"
    options = {
      host = "example.mysql.database.azure.com"
      port = "3306"
    }
    options_wo         = jsonencode({ user = "example_user", password = "example-password" })
    options_wo_version = 1
    properties         = { purpose = "testing" }
  }
  "http-schema" = {
    name            = "example_http"
    connection_type = "HTTP"
    parent          = "schemas/analytics.raw"
    options = {
      host   = "https://example.com"
      port   = "443"
    }
  }
}
```

## Import

| Resource | ID |
|---|---|
| `databricks_connection` | `<metastore_id>\|<full_name>` |

For a metastore-level connection `full_name` is the connection name; for a
schema-level connection it is `<catalog>.<schema>.<name>`.

## Notes

- `options` values are marked sensitive by the provider but still land in the
  Terraform state. Use `options_wo` with `options_wo_version` for credentials.
  Bumping `options_wo_version` triggers an update; changing `options_wo` alone
  is not detected because the value is never stored.
- `options_wo` requires a write-only-capable core (Terraform 1.11.0+ or
  OpenTofu 1.11.0+; the suite runs on OpenTofu 1.13.1).
- The connection creator and owner need `READ_SECRET` on any Unity Catalog
  secret referenced from `options`.
- The provider dropped the `secrets` map from its 1.148.0 schema; the module
  does not expose it. Secret references belong inline in `options` values.
- `connection_type` is uppercased and passed through; required option keys
  depend on the connection type and are validated by the API, not this module.
- `provider_config` and the computed `provisioning_info` block are not exposed.
- Map keys must be known at plan time. Explicit null map elements are outside
  the contract and surface as conversion errors.
