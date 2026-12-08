# equinix/fabric_precision_time_service

Map-keyed module for Equinix Fabric Precision Time services. Each entry
creates one `equinix_fabric_precision_time_service` over existing Fabric
connections.

**Billed service.** Each entry creates a billable Equinix Precision Time
service. `package.code` selects the billing package (`NTP_STANDARD`,
`NTP_ENTERPRISE`, `PTP_STANDARD` or `PTP_ENTERPRISE`) and the module cannot
know prices; `precision_time_price` reports the charges the API returns after
create. Applying creates the service; destroying it deprovisions it.

## Secrets in state

`ntp_keys` is a separate sensitive variable keyed by service key and key
number (`ntp_keys["<service key>"]["<key_number>"]`), so the NTP
authentication keys stay out of plan output. The provider does not mark the
NTP `key` attribute sensitive, and Terraform state stores it in plain text
regardless. Whether the API echoes the key back on read was not verified here;
if it does not, create may report an inconsistent result after apply.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `precision_time_services` | `map(object)` | — | Map of services keyed by an arbitrary unique identifier. |
| `ntp_keys` | `map(map(string))` | `{}` | NTP authentication keys keyed by service key and key number string. Sensitive. |

### `precision_time_services/<key>` object

| Attribute | Type | Required | Description |
|---|---|---|---|
| `name` | `string` | yes | 1 to 24 characters, letters, digits, `-` or `_` (validated). |
| `type` | `string` | yes | `NTP` or `PTP` (case-sensitive). |
| `package` | `object` | yes | `{ code = string }`, one of `NTP_STANDARD`, `NTP_ENTERPRISE`, `PTP_STANDARD`, `PTP_ENTERPRISE`. |
| `connections` | `list(object)` | yes | At least one `{ uuid = string }`; see below. |
| `ipv4` | `object` | yes | Timing master addresses; see below. |
| `ntp_advanced_configuration` | `list(object)` | no (default `[]`) | NTP authentication entries; see below. |
| `ptp_advanced_configuration` | `object` | no | PTP configuration; see below. |
| `timeouts` | `object` | no | `{ create = optional(string) }`, e.g. `"45m"`. Governs create, update and delete. |

There is no `project` input: the provider treats `project` as computed, and
the API assigns it. The module returns it as `project_id`.

### `connections` entries

| Attribute | Type | Required | Description |
|---|---|---|---|
| `uuid` | `string` | yes | Fabric connection uuid the service attaches to. |

### `ipv4` object

| Attribute | Type | Required | Description |
|---|---|---|---|
| `primary` | `string` | yes | Primary timing master IPv4 address. |
| `secondary` | `string` | yes | Secondary timing master IPv4 address. |
| `network_mask` | `string` | yes | IPv4 network mask (dotted quad). |
| `default_gateway` | `string` | yes | Default gateway IPv4 address. |

All four values are validated as dotted-quad IPv4 addresses at plan.

### `ntp_advanced_configuration` entries

| Attribute | Type | Required | Description |
|---|---|---|---|
| `type` | `string` | yes | `ASCII` or `HEX` (case-sensitive). |
| `key_number` | `number` | yes | Authentication key ID, whole number 1..65535; must be distinct within a service. |

The key itself is supplied through `ntp_keys[<service key>][<key_number>]`.
A missing entry fails at plan through the resource precondition.

### `ptp_advanced_configuration` object

| Attribute | Type | Required | Description |
|---|---|---|---|
| `time_scale` | `string` | yes | `ARB` or `PTP` (case-sensitive). |
| `domain` | `number` | yes | 0..127. |
| `priority1` | `number` | yes | 0..248. |
| `priority2` | `number` | yes | 0..248. |
| `log_announce_interval` | `number` | yes | -3..1. |
| `log_sync_interval` | `number` | yes | -5..1. |
| `log_delay_req_interval` | `number` | yes | -5..1. |
| `transport_mode` | `string` | yes | `MULTICAST`, `UNICAST` or `HYBRID` (case-sensitive). |
| `grant_time` | `number` | yes | 30..7200 seconds. |

All nine fields are required whenever the object is set, because the
provider sends zero values for omitted fields and dereferences `time_scale`
unconditionally (an invalid or null value panics the provider). The module
validates the enums and ranges at plan.

The provider does not send `log_delay_req_interval` when creating the service
(v5.0.0 through v5.4.1). The API applies its own value, so this field can
produce an inconsistent result after apply or a standing diff; the module
still requires it along with the other eight fields.

## Outputs

| Name | Description |
|---|---|
| `precision_time_services` | Map of key → `{ uuid, id, state, href, operational_status, connections, package, ptp_advanced_configuration, precision_time_price, project_id }`. `uuid` is the import ID. |

`ntp_advanced_configuration` is not returned because it echoes the key.

## Provider

This module only declares `required_providers` (`equinix/equinix`, floor
`>= 5.0.0`), never a `provider {}` block. Configure the provider (auth token
or `client_id`/`client_secret`) at the consumer's Terragrunt unit and pin the
exact version at the root.

Note: this module requires Terraform CLI. OpenTofu cannot install the
`equinix` provider from the registry (signature verification fails), and the
only workaround — manually installing the provider binary — is unsupported
and at the consumer's own risk.

## Billing and destroy behavior

- Create waits for `PROVISIONED` or `CONFIGURING`. A service that ends in
  `FAILED` keeps polling until `timeouts.create` expires (default 30m; 10m on
  provider 5.0.x).
- Destroy waits for `DEPROVISIONED` or 404 and reads its timeout from
  `timeouts.create` as well — `timeouts.delete` is never consulted.
- Destroy removes the service only; the Fabric connections are separate
  resources and are not deleted.
- `Read` treats any API error, including 404, as an error and does not remove
  the service from state. A service deleted outside Terraform needs
  `terraform state rm`.

## Update behavior

- In-place updates are supported only for `name`, `package.code`, `ipv4` and
  `ntp_advanced_configuration`, and only **one attribute per apply**; a plan
  with more fails at apply.
- `type` and `connections` have no update handler. A change plans in place but
  patches nothing; use `-replace` instead.
- Do not update `ptp_advanced_configuration` in place: the provider's update
  path has defects (numeric fields are converted through a rune conversion
  and `grant_time` is filled from the wrong field). Use `-replace`.
- `timeouts.create` governs create, update and delete.
- The provider's own acceptance tests expect a non-empty plan after apply, so
  a standing diff on this resource is possible.

For a forced replacement:

```sh
terraform apply -replace=equinix_fabric_precision_time_service.precision_time_service["<key>"]
```

## Example

An NTP service with one connection and an authentication key:

```hcl
precision_time_services = {
  "ntp-primary" = {
    name    = "ntp-primary"
    type    = "NTP"
    package = { code = "NTP_STANDARD" }
    connections = [
      { uuid = "87654321-4321-4321-4321-210987654321" }
    ]
    ipv4 = {
      primary         = "192.0.2.10"
      secondary       = "192.0.2.11"
      network_mask    = "255.255.255.0"
      default_gateway = "192.0.2.1"
    }
    ntp_advanced_configuration = [
      { type = "ASCII", key_number = 1 },
    ]
  }
}

ntp_keys = {
  "ntp-primary" = {
    "1" = "0123456789abcdef"
  }
}
```

A PTP service with all nine PTP fields:

```hcl
precision_time_services = {
  "ptp-primary" = {
    name    = "ptp-primary"
    type    = "PTP"
    package = { code = "PTP_STANDARD" }
    connections = [
      { uuid = "87654321-4321-4321-4321-210987654322" }
    ]
    ipv4 = {
      primary         = "198.51.100.10"
      secondary       = "198.51.100.11"
      network_mask    = "255.255.255.0"
      default_gateway = "198.51.100.1"
    }
    ptp_advanced_configuration = {
      time_scale             = "PTP"
      domain                 = 0
      priority1              = 128
      priority2              = 128
      log_announce_interval  = 1
      log_sync_interval      = -4
      log_delay_req_interval = -4
      transport_mode         = "MULTICAST"
      grant_time             = 300
    }
  }
}
```

The connections are Fabric connections to the Equinix Precision Time service
profile. A Terragrunt wiring example:

```hcl
dependency "fabric_connection" {
  config_path = "../fabric_connection"
  mock_outputs = {
    connections = {
      "time-primary" = { uuid = "00000000-0000-0000-0000-000000000000" }
    }
  }
  mock_outputs_merge_strategy_with_state  = "deep_map_only"
  mock_outputs_allowed_terraform_commands = ["validate", "plan", "output"]
}
```

Then reference
`dependency.fabric_connection.outputs.connections["time-primary"].uuid`. The
connection must exist before the service is applied.

## Import

- `equinix_fabric_precision_time_service` ← `<uuid>`
- The importer passes the ID through; no parent ID is needed.
- Because `Read` does not tolerate 404, importing an ID that no longer exists
  returns a refresh error rather than a clean "not found".
- The importer was confirmed from the provider source and a scratch
  `terraform import` probe; a full refresh after import was not tested here.

## Related modules

- `equinix/fabric_connection` — the Fabric connections the service attaches
  to.
