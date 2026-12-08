# github/custom-properties

Module for GitHub organization custom property definitions and repository
property values (`github_organization_custom_properties`,
`github_repository_custom_property`).

`properties` defines the organization-level schema (name, type, allowed
values). `repository_properties` assigns values to repositories. Property
values for a definition created in the same module are wired to that
definition automatically; values for definitions managed elsewhere still
need a `property_type`.

## Auth

The provider reads `GITHUB_TOKEN` and `GITHUB_OWNER` from the environment. No
token is committed. Organization property definitions require organization
owner or custom-properties administration access. Repository values require
repository administration write access. See GitHub's custom properties
documentation for the exact fine-grained permission names.

## Provider versions

- Module floor: `integrations/github >= 6.9.0`.
- Terraform/OpenTofu >= 1.9.0 is required because the repository-value
  validations reference both variables.
- `values_editable_by` needs provider v6.9.0; the `url` value type needs
  v6.11.0.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `properties` | `map(object)` | `{}` | Organization property definitions keyed by property name. |
| `repository_properties` | `map(object)` | `{}` | Repository property values keyed by arbitrary identifier (convention `<repository>:<property>`). |

Plan-time validations: property types are `string`, `single_select`,
`multi_select`, `true_false` or `url`; `allowed_values` is required for the
two select types and null otherwise; a `single_select` default must be in
`allowed_values`; `true_false` values are `"true"` or `"false"`;
`values_editable_by` is `org_actors` or `org_and_repo_actors`; assignments
carry exactly one value unless the type is `multi_select`; values for
select-typed definitions must be in `allowed_values`; the same
`(repository, property)` pair does not appear twice.

### `properties` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `value_type` | `string` | `"string"` | `string`, `single_select`, `multi_select`, `true_false` or `url`. |
| `required` | `bool` | `false` | Whether every repository must have a value. |
| `description` | `string` | `null` | Property description. |
| `default_value` | `string` | `null` | Value applied to repositories without an explicit value. |
| `allowed_values` | `list(string)` | `null` | Allowed values for `single_select` / `multi_select`. |
| `values_editable_by` | `string` | `null` | `org_actors` or `org_and_repo_actors`. |

### `repository_properties` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `repository` | `string` | — | Repository name. |
| `property_name` | `string` | — | Organization property name. |
| `property_type` | `string` | `null` | Property type; required when the definition is not in `properties`, otherwise derived from it. |
| `property_value` | `list(string)` | — | One value, or one or more for `multi_select`. |

## Outputs

`property_names` — map of definition key => property name;
`repository_property_ids` — map of assignment key => assignment ID
(`<org>:<repo>:<property>`).

## Import

- `github_organization_custom_properties` ← `<property_name>`
- `github_repository_custom_property` ← `<org>:<repo>:<property>`

## Notes

- Definitions are organization-wide. Removing a definition also removes its
  values from repositories.
- `property_type` and `property_name` on an assignment are `ForceNew`.
- `property_value` is a set in the provider; `multi_select` order is not
  significant.
- The provider schema has no default for `value_type`; this module defaults
  it to `string`.
- A `required = true` definition does not have to set `default_value`; when it
  does, repositories without an explicit value inherit that default.

## Example

```hcl
properties = {
  "environment" = {
    value_type     = "single_select"
    required       = true
    allowed_values = ["development", "staging", "production"]
    default_value  = "development"
  }
  "owner" = {
    value_type = "string"
  }
}

repository_properties = {
  "example-repo:environment" = {
    repository     = "example-repo"
    property_name  = "environment"
    property_value = ["production"]
  }
  "example-repo:owner" = {
    repository     = "example-repo"
    property_name  = "owner"
    property_value = ["platform-team"]
  }
}
```
