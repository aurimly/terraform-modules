# equinix/fabric_network

Map-keyed module for Equinix Fabric networks (EVPLAN, EPLAN, IPWAN,
EVPTREE, EPTREE) — the multipoint and point-to-point networks that
connections attach to through NETWORK access points.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `networks` | `map(object)` | — | Networks keyed by an arbitrary unique identifier. |

### `networks/<key>` object

| Attribute | Type | Required | Description |
|---|---|---|---|
| `name` | `string` | yes | 1–24 characters of letters, digits, hyphens or underscores (validated). |
| `type` | `string` | yes | `EVPLAN`, `EPLAN`, `IPWAN`, `EVPTREE` or `EPTREE` (validated). |
| `scope` | `string` | yes | `REGIONAL`, `GLOBAL` or `LOCAL` (validated). `REGIONAL` requires `location.region` (validated). |
| `location` | `object` | no | `{ ibx, metro_code, metro_name, region }`, all optional strings. |
| `project` | `object` | yes | `{ project_id = string }` — Equinix IAM project id (validated non-empty). |
| `notifications` | `list(object)` | yes | At least one entry (provider MinItems 1). |

### `notifications` entry

| Attribute | Type | Required | Description |
|---|---|---|---|
| `type` | `string` | yes | `ALL`, `CONNECTION_APPROVAL`, `SALES_REP_NOTIFICATIONS` or `NOTIFICATIONS` (validated). |
| `emails` | `list(string)` | yes | Contact emails (shape-validated). |
| `send_interval` | `string` | no | Send interval. |

## Outputs

| Name | Description |
|---|---|
| `networks` | Map of key → `{ uuid, id, state, href, connections_count }`. `uuid` is the import ID and the value to wire into `fabric_connection` (NETWORK access point, `network.uuid`). |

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

The provider ships no force-new flags and patches changed fields on update.
The API rejects deleting a network that still has connections attached
(`connections_count` in the output tells you how many).

## Safe destroy

Detach the connections first (remove them from the consuming modules and
apply), then remove the network. Renaming a map key destroys and recreates
the network — treat keys as stable identifiers.

## Import

- `equinix_fabric_network` ← `<uuid>`

## Example

```hcl
networks = {
  "global-evplan" = {
    name  = "example-evplan"
    type  = "EVPLAN"
    scope = "GLOBAL"
    project = {
      project_id = "123456789012345"
    }
    notifications = [
      {
        type   = "ALL"
        emails = ["ops@example.com"]
      }
    ]
  }
  "regional-ipwan" = {
    name  = "example-ipwan"
    type  = "IPWAN"
    scope = "REGIONAL"
    location = {
      region = "US"
    }
    project = {
      project_id = "123456789012345"
    }
    notifications = [
      {
        type   = "NOTIFICATIONS"
        emails = ["ops@example.com"]
      }
    ]
  }
}
```

## Related modules

- `equinix/fabric_connection` — connections attach to the network through
  NETWORK access points using the network `uuid`.
- `equinix/fabric_cloud_router` — FCRs route between networks.
- `equinix/fabric_stream` — stream telemetry from network assets by
  attaching them to a stream.
