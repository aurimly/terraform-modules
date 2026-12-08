# equinix/fabric_service_profile

Map-keyed module for Equinix Fabric service profiles (the seller side of
`fabric_connection`): a profile defines what buyers can connect to — access
point configs, ports, virtual devices, metros, custom fields and marketing
information.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `service_profiles` | `map(object)` | — | Service profiles keyed by an arbitrary unique identifier. |

### `service_profiles/<key>` object

| Attribute | Type | Required | Description |
|---|---|---|---|
| `name` | `string` | yes | Customer-assigned profile name. |
| `description` | `string` | yes | User-provided service description. |
| `type` | `string` | yes | `L2_PROFILE`, `L3_PROFILE`, `ECIA_PROFILE`, `ECMC_PROFILE`, `IA_PROFILE` or `IX_PROFILE` (validated). |
| `visibility` | `string` | no | `PUBLIC` or `PRIVATE` (validated). Set it explicitly — see operational notes. |
| `state` | `string` | no | `ACTIVE`, `PENDING_APPROVAL`, `DELETED` or `REJECTED` (validated). Set `ACTIVE` explicitly — see operational notes. |
| `view_point` | `string` | no | `aSide` or `zSide` (case-sensitive). |
| `tags` | `list(string)` | no | Tags attached to the profile. |
| `allowed_emails` | `list(string)` | no | Buyer contact emails allowed to use a private profile (shape-validated). |
| `project` | `object` | no | `{ project_id = string }`. |
| `notifications` | `list(object)` | no | `{ type, emails, send_interval }`; `type` per the provider docs (`ALL`, `CONNECTION_APPROVAL`, `SALES_REP_NOTIFICATIONS`, `NOTIFICATIONS`, and `BANDWIDTH_ALERT` appears in examples — not enum-validated here). |
| `access_point_type_configs` | `list(object)` | no | Access point config entries (below). |
| `custom_fields` | `list(object)` | no | `{ label, data_type, required }` required; `description`, `options`, `capture_in_email` optional. |
| `marketing_info` | `object` | no | `{ logo, promotion, process_step }`; `process_step` is a list of `{ title, sub_title, description }`. |
| `metros` | `list(object)` | no | `{ code, display_name, ibxs, in_trail, name, seller_regions }`. |
| `ports` | `list(object)` | no | `{ type, uuid }` required; `cross_connect_id`, `seller_region`, `seller_region_description`, `location` optional. |
| `virtual_devices` | `list(object)` | no | `{ type, uuid }` required; `interface_uuid`, `location` optional. |

### `access_point_type_configs` entry

| Attribute | Type | Required | Description |
|---|---|---|---|
| `type` | `string` | yes | `COLO` or `VD` (validated). |
| `allow_bandwidth_auto_approval` | `bool` | no | Buyer can change connection bandwidth without seller approval. |
| `allow_bandwidth_upgrade` | `bool` | no | Bandwidth upgrade availability (default false upstream). |
| `allow_custom_bandwidth` | `bool` | no | Buyer can customize bandwidth. |
| `allow_remote_connections` | `bool` | no | Allow remote connections. |
| `bandwidth_alert_threshold` | `number` | no | Percentage of port bandwidth at which an allocation alert fires. |
| `connection_label` | `string` | no | Custom name for connections created against the profile. |
| `connection_redundancy_required` | `bool` | no | Mandate redundant connections. |
| `enable_auto_generate_service_key` | `bool` | no | Auto-generate service keys. |
| `selective_redundancy` | `bool` | no | Optional redundant connections. |
| `supported_bandwidths` | `list(number)` | no | Supported bandwidth values. |
| `api_config` | `object` | no | `{ allow_over_subscription, api_available, bandwidth_from_api, equinix_managed_port, equinix_managed_vlan, integration_id, over_subscription_limit }`, all optional. |
| `authentication_key` | `object` | no | `{ description, label, required }`, all optional. |
| `link_protocol_config` | `object` | no | `{ encapsulation, encapsulation_strategy, reuse_vlan_s_tag }`; `encapsulation` is `UNTAGGED`, `DOT1Q` or `QINQ`. |

## Outputs

| Name | Description |
|---|---|
| `service_profiles` | Map of key → `{ uuid, id, state, href, self_profile }`. `uuid` is the import ID. |

## Provider

This module only declares `required_providers` (`equinix/equinix`, floor
`>= 5.0.0`), never a `provider {}` block. Configure the provider (auth token
or `client_id`/`client_secret`) at the consumer's Terragrunt unit and pin the
exact version at the root.

Note: this module requires Terraform CLI. OpenTofu cannot install the
`equinix` provider from the registry (signature verification fails), and the
only workaround — manually installing the provider binary — is unsupported
and at the consumer's own risk.

## Operational notes

- `state`, `visibility` and `view_point` are optional upstream but not
  computed: the read writes the API values back, so leaving them unset can
  show a perpetual plan diff on a live account. Set `visibility` and
  `state = "ACTIVE"` explicitly. (Observation from the provider source; not
  verified against a live account.)
- The seller-side `ports` and `virtual_devices` uuids are existing Fabric
  objects you already own — they come from the consumer side and are not
  managed by this module.
- The update is a PUT with the full payload: a partial change re-sends
  everything, so unrelated unset fields follow the upstream defaults on
  every apply.
- Delete waits for the upstream state `DELETED`.

## Safe destroy

Deleting a profile with live connections attached is rejected by the API;
remove the connections first. Renaming a map key destroys and recreates the
profile — treat keys as stable identifiers.

## Import

- `equinix_fabric_service_profile` ← `<uuid>`

## Example

```hcl
service_profiles = {
  "l2-colo" = {
    name        = "example-l2-profile"
    description = "Service profile for receiving connections"
    type        = "L2_PROFILE"
    visibility  = "PUBLIC"
    state       = "ACTIVE"
    view_point  = "aSide"
    project = {
      project_id = "123456789012345"
    }
    notifications = [
      {
        type   = "ALL"
        emails = ["ops@example.com"]
      }
    ]
    allowed_emails = ["buyer@example.com"]
    access_point_type_configs = [
      {
        type                           = "COLO"
        allow_remote_connections       = true
        allow_custom_bandwidth         = true
        allow_bandwidth_auto_approval  = false
        connection_redundancy_required = false
        connection_label               = "example-tag"
        bandwidth_alert_threshold      = 10
        supported_bandwidths           = [100, 500]
        link_protocol_config = {
          encapsulation = "DOT1Q"
        }
      }
    ]
    metros = [
      {
        code = "SV"
        name = "Silicon Valley"
      }
    ]
  }
}
```

## Related modules

- `equinix/fabric_connection` — buyers connect through a service profile
  referenced by its `uuid`.
- `equinix/fabric_service_token` — the token alternative for inviting
  connections.
