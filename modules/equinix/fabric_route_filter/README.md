# equinix/fabric_route_filter

Map-keyed module for Equinix Fabric route filter policies with their rules
and connection attachments. Each `route_filters` entry creates one
`equinix_fabric_route_filter`; `rules` and `connection_attachments` reference
filters by key and create `equinix_fabric_route_filter_rule` /
`equinix_fabric_connection_route_filter` resources against them.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `route_filters` | `map(object)` | — | Route filter policies keyed by an arbitrary unique identifier. |
| `rules` | `map(object)` | — | Filter rules keyed by an arbitrary unique identifier. |
| `connection_attachments` | `map(object)` | — | Connection attachments keyed by an arbitrary unique identifier. |

### `route_filters/<key>` object

| Attribute | Type | Required | Description |
|---|---|---|---|
| `name` | `string` | yes | Filter policy name. |
| `type` | `string` | yes | `BGP_IPv4_PREFIX_FILTER` or `BGP_IPv6_PREFIX_FILTER` (validated). |
| `description` | `string` | no | Customer-provided description. |
| `project` | `object` | yes | `{ project_id = string }` — Equinix IAM project id (validated non-empty). |

### `rules/<key>` object

| Attribute | Type | Required | Description |
|---|---|---|---|
| `filter_key` | `string` | yes | Key into `route_filters` (validated to exist). |
| `name` | `string` | no | Rule name; optional upstream. Unique per filter among named rules (validated). |
| `prefix` | `string` | yes | CIDR, e.g. `192.168.0.0/24` (shape-validated; family-vs-type enforced by the API at apply). |
| `prefix_match` | `string` | no | `orlonger` or `exact` (validated); omit for the upstream default `orlonger`. |
| `description` | `string` | no | Create-only in practice (see update behavior). |

### `connection_attachments/<key>` object

| Attribute | Type | Required | Description |
|---|---|---|---|
| `filter_key` | `string` | yes | Key into `route_filters` (validated to exist). |
| `connection_id` | `string` | yes | Fabric connection uuid (typically a `fabric_connection` output). One attachment per filter, connection and direction (validated). |
| `direction` | `string` | yes | `INBOUND` or `OUTBOUND` (validated). |

## Outputs

| Name | Description |
|---|---|
| `route_filters` | Map of key → `{ uuid, state, type, not_matched_rule_action, rules_count, connections_count, href }`. `uuid` is the import ID. |
| `rules` | Map of key → `{ uuid, state, type, prefix, prefix_match, action, href }`, keyed by the same keys as `var.rules`. |
| `connection_attachments` | Map of key → `{ uuid, attachment_status, type, direction, href }`. |

## Provider

This module only declares `required_providers` (`equinix/equinix`, floor
`>= 5.0.0`), never a `provider {}` block. Configure the provider (auth token
or `client_id`/`client_secret`) at the consumer's Terragrunt unit and pin the
exact version at the root.

Note: this module requires Terraform CLI. OpenTofu cannot install the
`equinix` provider from the registry (signature verification fails), and the
only workaround — manually installing the provider binary — is unsupported
and at the consumer's own risk.

## Update behavior

Verified against the provider source (equinix v5.4.0):

- **Filters update `name` and `description` in place.** `project_id` also
  patches in place per the provider source (`/project/projectId`), but
  moving a filter between projects is remote behavior this module cannot
  verify offline — treat it as advanced and test before relying on it.
  `type` is create-only in practice: changing it triggers an upstream
  Update that patches nothing, and the state re-parse reverts the value —
  a permanent plan diff (or an apply-time API rejection). To change the
  type, recreate the filter under a new map key.
- **Rules update `name`, `prefix` and `prefix_match` in place.** `description`
  is create-only — recreate the rule under a new key to change it.
- **Moving a rule to another filter is safe.** The module keys rule resources
  by `filter_key:rule_key`, so a parent change is an honest destroy + create.
  Without this, the upstream resource would call Update with nothing to patch
  on the old filter and the rule would never move.
- **Attachments update `direction` in place** (the provider re-attaches with
  the new direction). `connection_id` and `route_filter_id` are
  force-new — changing either replaces the attachment. Whether the attachment
  uuid survives a direction re-attach is API behavior this module cannot
  verify offline.

## Safe destroy

The API rejects deleting a filter that still has rules or attachments.
Terraform's reverse dependency order handles entries removed in the same
apply; when decommissioning gradually, remove the `rules` /
`connection_attachments` entries first and apply, then remove the filter.
Renaming any map key destroys and recreates the corresponding resource —
treat keys as stable identifiers.

## Import

- `equinix_fabric_route_filter` ← `<uuid>`
- **Rules and connection attachments cannot be imported.** The provider reads
  these resources with the parent filter / connection id taken from state and
  ships no import override, so importing them cannot succeed — and when the
  read hits a 404 it removes the resource from state instead of erroring.
  Brownfield rules and attachments must be re-created under this module (or
  managed out-of-band with acknowledged drift).

## Example

```hcl
route_filters = {
  "onprem-inbound-v4" = {
    name = "example-rf-v4"
    type = "BGP_IPv4_PREFIX_FILTER"
    project = {
      project_id = "123456789012345"
    }
  },
}

rules = {
  "branch-a" = {
    filter_key   = "onprem-inbound-v4"
    name         = "example-branch-a"
    prefix       = "192.168.0.0/24"
    prefix_match = "orlonger"
  },
  "branch-b" = {
    filter_key = "onprem-inbound-v4"
    prefix     = "10.0.0.0/16"
  },
}

connection_attachments = {
  "fcr-inbound" = {
    filter_key    = "onprem-inbound-v4"
    connection_id = "87654321-4321-4321-4321-210987654321"
    direction     = "INBOUND"
  },
}
```

Wire `connection_id` from a `fabric_connection` unit:

```hcl
dependency "connection" {
  config_path = "../connection"
}

locals {
  connection_id = dependency.connection.outputs.connections["example-fcr-sp"].uuid
}
```

## Related modules

- `equinix/fabric_cloud_router` — route filters pair with FCR BGP sessions
  to control which prefixes Equinix accepts or advertises.
- `equinix/fabric_route_aggregation` — the aggregation counterpart for
  on-prem prefix aggregation.
- `equinix/fabric_connection` — the connections the filters attach to.
- `equinix/fabric_routing_protocol` — the BGP sessions the filters apply to.
