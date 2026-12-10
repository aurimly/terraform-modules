# akamai/api-definitions

Map-keyed module for Akamai API Definitions: APIs
(`akamai_apidefinitions_api`) from Akamai JSON, versioned resource
operations (`akamai_apidefinitions_resource_operations`), and
staging/production activations (`akamai_apidefinitions_activation`).
Operations and activations reference an in-module API by key, or an
existing API by raw ID.

Researched against provider 12.x source; the `required_providers` floor
stays the repo-wide akamai `>= 12.0.0`.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `apis` | `map(object)` | `{}` | APIs keyed by an arbitrary stable ID. |
| `resource_operations` | `map(object)` | `{}` | Resource-operation sets keyed by an arbitrary stable ID. |
| `activations` | `map(object)` | `{}` | Activations keyed by an arbitrary stable ID. |

### `apis` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `contract_id` | `string` | — | Bare contract ID (no `ctr_` prefix). Cannot be changed in place; remove and re-create. |
| `group_id` | `number` | — | Numeric group ID (no `grp_` prefix). Cannot be changed in place. |
| `api` | `string` | — | Akamai API JSON. Must not contain `contractId`, `groupId`, `id`, or `recordVersion`. |

### `resource_operations` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `api_key` | `string` | `null` | Key of an in-module API. Exactly one of `api_key` / `api_id`. |
| `api_id` | `number` | `null` | Raw API ID. |
| `resource_operations` | `string` | — | JSON object containing an `operations` object. |

### `activations` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `api_key` | `string` | `null` | Key of an in-module API. Exactly one of `api_key` / `api_id`. |
| `api_id` | `number` | `null` | Raw API ID; requires `version`. |
| `version` | `number` | `null` | Version to activate. Defaults to the API's `latest_version` when keyed; required with a raw `api_id`. |
| `network` | `string` | — | `STAGING` or `PRODUCTION`. Cannot be changed in place. |
| `notes` | `string` | `null` | Activation notes, up to 1000 characters. |
| `notification_recipients` | `list(string)` | `[]` | Up to 30 email addresses notified of the result. |
| `auto_acknowledge_warnings` | `bool` | `false` | Acknowledge provider warnings and continue. |

## Outputs

| Name | Description |
|---|---|
| `api_ids` | API IDs keyed like `apis`. |
| `api_latest_versions` | Latest API versions keyed like `apis`. |
| `api_staging_versions` | Versions currently deployed in staging keyed like `apis`. |
| `api_production_versions` | Versions currently deployed in production keyed like `apis`. |
| `resource_operations_versions` | Version updated by each operation set, keyed like `resource_operations`. |
| `activation_statuses` | Activation result status keyed like `activations`. |

## Provider

Requires `akamai/akamai >= 12.0.0` and Terraform/OpenTofu `>= 1.9.0` (the
module uses cross-variable validation). Configure the provider at the consumer
unit level; this module does not declare a `provider` block.

## Behavior notes

- **Strict API JSON.** The provider decodes `api` with unknown fields
  disallowed. `contractId`, `groupId`, `id`, and `recordVersion` must not
  appear inside the payload — they are resource attributes. A minimal payload
  is `{"name": "example-api", "hostnames": ["example.com"]}`.
- **Versioning.** Updates clone the latest version when it is locked and then
  update the clone; `latest_version` advances. A keyed activation without
  `version` follows the latest version, so it re-activates whenever the API
  or its operations change. Pin `version` to freeze an activation.
- **Operations.** A resource-operation set upserts into the latest API
  version; destroy removes its operations from the latest version, which may
  be newer than a pinned activation version.
- **Deletion.** Destroying an API deactivates both networks first, then
  deletes the endpoint, or hides it when staging or production state exists
  (the provider decides from the endpoint read before deactivation).
  `prevent_destroy` is set on the API resource — remove the lifecycle guard
  locally before deleting.
- **Activation warnings.** Activations verify the target version first;
  provider warnings stop the run unless `auto_acknowledge_warnings = true`.
  A failed activation on the target network clones the version before
  retrying (provider behavior).
- **Recipients.** `notification_recipients` is a set at the provider, so
  order is not significant.

## Import

- API: `<api_id>:<version>`
- Resource operations: `<api_id>:<version>`
- Activation: `<api_id>:<NETWORK>` (the API must be active on that network)

## Example

```hcl
module "api_definitions" {
  source = "git::ssh://git@github.com/aurimly/terraform-modules.git//modules/akamai/api-definitions?ref=v2.84.0"

  apis = {
    example = {
      contract_id = "1-AB12"
      group_id    = 12345
      api = jsonencode({
        name      = "example-api"
        hostnames = ["example.com"]
      })
    }
  }

  resource_operations = {
    example = {
      api_key = "example"
      resource_operations = jsonencode({
        operations = {
          "/example" = {
            getExample = {
              method  = "GET"
              purpose = "login"
            }
          }
        }
      })
    }
  }

  activations = {
    staging = {
      api_key = "example"
      network = "STAGING"
    }
  }
}
```
