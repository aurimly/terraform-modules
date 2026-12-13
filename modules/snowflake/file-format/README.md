# snowflake/file-format

Map-keyed module for Snowflake file formats inside existing schemas. Each entry
creates one typed resource selected by `type`:
`snowflake_file_format_csv`, `_json`, `_parquet`, `_avro`, `_orc` or `_xml`. The
generic `snowflake_file_format` resource is deprecated since provider v2.19.0
and is not wrapped here.

Requires the `snowflake` provider (`snowflakedb/snowflake`, Terraform-only —
OpenTofu is not tested against it) version 2.21.0 or newer (the typed file
format resources are preview in 2.19–2.20 and stable from 2.21.0); configure it
at the consumer unit level.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `file_formats` | `map(object)` | `{}` | Map of file formats keyed by an arbitrary unique ID. |

Plan-time validation: `type` matches its enum (case-insensitive), `database`,
`schema` and `name` contain none of the characters the provider excludes on
identifiers (`"`, `|`, `.`), each entry sets exactly the one options block that
matches its type, `compression` and `binary_format` match their provider enums,
and `(database, schema, name)` triples are unique case-insensitively.

### `file_formats` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `database` | `string` | — | Existing database identifier containing the file format. |
| `schema` | `string` | — | Existing schema identifier containing the file format. |
| `name` | `string` | — | File format identifier; unique within the schema. |
| `type` | `string` | — | `CSV`, `JSON`, `PARQUET`, `AVRO`, `ORC` or `XML` (case-insensitive). Selects the resource. |
| `comment` | `string` | `null` | Free-form description shown in `SHOW FILE FORMATS`. |
| `csv` ... `xml` | `object` | `null` | Type-specific options; exactly the block matching `type` must be set. Every option defaults to `null` (Snowflake default). |

### `csv` options

| Attribute | Type | Description |
|---|---|---|
| `binary_format` | `string` | Binary encoding: `HEX`, `BASE64`, `UTF8`. |
| `compression` | `string` | `AUTO`, `GZIP`, `BZ2`, `BROTLI`, `ZSTD`, `DEFLATE`, `RAW_DEFLATE`, `NONE`. |
| `date_format` | `string` | Date format string; `AUTO` auto-detects. |
| `empty_field_as_null` | `bool` | Treat empty fields as NULL. |
| `encoding` | `string` | Source character set, e.g. `UTF8`, `ISO88591`, `BIG5`, `EUCJP`; see the Snowflake `CREATE FILE FORMAT` docs for the full list. |
| `error_on_column_count_mismatch` | `bool` | Error when a record's column count differs from the table. |
| `escape` | `string` | Single-character escape for field values; `NONE` disables. |
| `escape_unenclosed_field` | `string` | Single-character escape for unenclosed fields; `NONE` disables. |
| `field_delimiter` | `string` | Field separator; `NONE` disables. |
| `field_optionally_enclosed_by` | `string` | Enclosure character; `NONE` disables. |
| `file_extension` | `string` | Extension used when unloading to a stage. |
| `multi_line` | `bool` | Allow embedded record delimiters. |
| `null_if` | `list(string)` | Strings converted to SQL NULL. An empty list and a list with one empty string are indistinguishable in `DESCRIBE` — the provider cannot detect that external change. |
| `parse_header` | `bool` | Use the first line as column names. |
| `record_delimiter` | `string` | Record separator; `NONE` disables. |
| `replace_invalid_characters` | `bool` | Replace invalid UTF-8 instead of erroring. |
| `skip_blank_lines` | `bool` | Skip blank lines. |
| `skip_byte_order_mark` | `bool` | Skip a leading BOM. |
| `skip_header` | `number` | Number of leading lines to skip; `-1` uses the Snowflake default. |
| `time_format` | `string` | Time format string; `AUTO` auto-detects. |
| `timestamp_format` | `string` | Timestamp format string; `AUTO` auto-detects. |
| `trim_space` | `bool` | Trim leading/trailing whitespace in fields. |

### `json` options

| Attribute | Type | Description |
|---|---|---|
| `allow_duplicate` | `bool` | Allow duplicate object field names; the last value is retained. |
| `binary_format` | `string` | `HEX`, `BASE64`, `UTF8`. |
| `compression` | `string` | `AUTO`, `GZIP`, `BZ2`, `BROTLI`, `ZSTD`, `DEFLATE`, `RAW_DEFLATE`, `NONE`. |
| `date_format` | `string` | Date format string. |
| `enable_octal` | `bool` | Allow octal numerals. |
| `file_extension` | `string` | Extension used when unloading. |
| `ignore_utf8_errors` | `bool` | Skip UTF-8 errors instead of failing. |
| `multi_line` | `bool` | Allow newlines inside string values. |
| `null_if` | `list(string)` | Strings converted to SQL NULL. |
| `replace_invalid_characters` | `bool` | Replace invalid UTF-8 instead of erroring. |
| `skip_byte_order_mark` | `bool` | Skip a leading BOM. |
| `strip_null_values` | `bool` | Omit NULL object fields when parsing staged JSON. |
| `strip_outer_array` | `bool` | Parse a top-level JSON array as rows instead of one value. |
| `time_format` | `string` | Time format string. |
| `timestamp_format` | `string` | Timestamp format string. |
| `trim_space` | `bool` | Trim whitespace in string values. |

### `parquet` options

| Attribute | Type | Description |
|---|---|---|
| `binary_as_text` | `bool` | Interpret BINARY as text. |
| `compression` | `string` | `AUTO`, `LZO`, `SNAPPY`, `NONE`. |
| `null_if` | `list(string)` | Strings converted to SQL NULL. |
| `replace_invalid_characters` | `bool` | Replace invalid UTF-8 instead of erroring. |
| `trim_space` | `bool` | Trim whitespace in string values. |
| `use_logical_type` | `bool` | Interpret logical types (TIME, DATE, ...) when loading. |
| `use_vectorized_scanner` | `bool` | Use the vectorized scanner. |

### `avro` options

| Attribute | Type | Description |
|---|---|---|
| `compression` | `string` | `AUTO`, `GZIP`, `BROTLI`, `ZSTD`, `DEFLATE`, `RAW_DEFLATE`, `NONE`. |
| `null_if` | `list(string)` | Strings converted to SQL NULL. |
| `replace_invalid_characters` | `bool` | Replace invalid UTF-8 instead of erroring. |
| `trim_space` | `bool` | Trim whitespace in string values. |

### `orc` options

| Attribute | Type | Description |
|---|---|---|
| `null_if` | `list(string)` | Strings converted to SQL NULL. |
| `replace_invalid_characters` | `bool` | Replace invalid UTF-8 instead of erroring. |
| `trim_space` | `bool` | Trim whitespace in string values. |

### `xml` options

| Attribute | Type | Description |
|---|---|---|
| `compression` | `string` | `AUTO`, `GZIP`, `BZ2`, `BROTLI`, `ZSTD`, `DEFLATE`, `RAW_DEFLATE`, `NONE`. |
| `disable_auto_convert` | `bool` | Do not convert XML values to other types automatically. |
| `ignore_utf8_errors` | `bool` | Skip UTF-8 errors instead of failing. |
| `preserve_space` | `bool` | Preserve whitespace in element values. |
| `replace_invalid_characters` | `bool` | Replace invalid UTF-8 instead of erroring. |
| `skip_byte_order_mark` | `bool` | Skip a leading BOM. |
| `strip_outer_element` | `bool` | Omit the outer XML element when parsing. |

## Outputs

| Name | Description |
|---|---|
| `file_format_fully_qualified_names` | Map of key => fully qualified name (quoted form). Pass to `snowflake/stage`'s `file_format.format_name`, external table `FORMAT_NAME` clauses and grants. |
| `file_format_ids` | Map of key => Terraform provider ID (quoted `database.schema.name`, used for imports). |

## Example

```hcl
file_formats = {
  "events_csv" = {
    database = "DB_ANALYTICS"
    schema   = "RAW"
    name     = "FMT_EVENTS_CSV"
    type     = "CSV"
    csv = {
      compression                    = "GZIP"
      field_delimiter                = "|"
      skip_header                    = 1
      empty_field_as_null            = true
      error_on_column_count_mismatch = false
      trim_space                     = true
    }
  }
  "telemetry_parquet" = {
    database = "DB_ANALYTICS"
    schema   = "RAW"
    name     = "FMT_TELEMETRY_PARQUET"
    type     = "PARQUET"
    parquet = {
      compression = "SNAPPY"
    }
  }
}
```

## Notes

- The role running Terraform needs CREATE FILE FORMAT on the target schema.
- Prefer a named file format over inline format options: `snowflake/stage` points
  at it through `file_format.format_name`, and downstream pipes, external tables
  and COPY statements reuse the same definition.
- A file format cannot be dropped while a dependent external table exists; drop
  the external table first. Deleting a file format entry here recreates nothing —
  the resource is gone from state and the object is dropped.
- `null_if` changes between an empty list and `[""]` are not detectable in
  `DESCRIBE`, so align config and state manually if that distinction matters.
- Under the typed resources, most booleans are provider tri-state strings
  (`"true"`/`"false"`). The module exposes them as `bool` and converts; leaving
  a value unset keeps the Snowflake default.

## Import

The ID is the quoted `"<database>"."<schema>"."<name>"` triple:

```shell
terraform import 'snowflake_file_format_csv.csv["events_csv"]' '"DB_ANALYTICS"."RAW"."FMT_EVENTS_CSV"'
terraform import 'snowflake_file_format_parquet.parquet["telemetry_parquet"]' '"DB_ANALYTICS"."RAW"."FMT_TELEMETRY_PARQUET"'
```
