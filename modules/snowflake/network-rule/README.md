# snowflake/network-rule

Map-keyed module for Snowflake network rules. Each entry creates one
`snowflake_network_rule`; the `database` and `schema` must already exist.

Requires the `snowflake` provider (`snowflakedb/snowflake`, Terraform-only —
OpenTofu is not tested against it) version 2.23.0 or newer: the full type/mode
enums (`IPV6`, `COMPUTE_POOL`, `SNOWFLAKE_MANAGED_STORAGE_VOLUME` in 2.22.0;
`DATA_CONNECTIVITY_PROXY_EGRESS` in 2.23.0) are only accepted from that release.
Configure the provider at the consumer unit level.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `network_rules` | `map(object)` | `{}` | Map of network rules keyed by an arbitrary unique ID. |

Plan-time validation: `database`, `schema` and `name` are non-empty and contain
none of `"`, `|`, `.`; `type` is one of `IPV4`, `IPV6`, `AWSVPCEID`,
`AZURELINKID`, `GCPPSCID`, `HOST_PORT`, `PRIVATE_HOST_PORT`, `COMPUTE_POOL`;
`mode` is one of `INGRESS`, `INTERNAL_STAGE`, `SNOWFLAKE_MANAGED_STORAGE_VOLUME`,
`EGRESS`, `POSTGRES_INGRESS`, `POSTGRES_EGRESS`,
`DATA_CONNECTIVITY_PROXY_EGRESS` (both case-insensitive); documented
compatibility rules hold (`IPV6`/`COMPUTE_POOL` require `INGRESS`;
`PRIVATE_HOST_PORT` requires `EGRESS`; `SNOWFLAKE_MANAGED_STORAGE_VOLUME`
requires `AWSVPCEID`; `DATA_CONNECTIVITY_PROXY_EGRESS` requires `HOST_PORT`);
`value_list` is non-empty with no blank entries; `(database, schema, name)`
triples are unique case-insensitively.

### `network_rules` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `database` | `string` | — | Existing database containing the rule. |
| `schema` | `string` | — | Existing schema containing the rule. |
| `name` | `string` | — | Rule identifier; unique within the schema. |
| `type` | `string` | — | Identifier type: `IPV4`, `IPV6` (AWS only), `AWSVPCEID`, `AZURELINKID`, `GCPPSCID`, `HOST_PORT`, `PRIVATE_HOST_PORT`, `COMPUTE_POOL`. |
| `mode` | `string` | — | Traffic direction/use: `INGRESS`, `INTERNAL_STAGE`, `SNOWFLAKE_MANAGED_STORAGE_VOLUME`, `EGRESS`, `POSTGRES_INGRESS`, `POSTGRES_EGRESS`, `DATA_CONNECTIVITY_PROXY_EGRESS`. |
| `value_list` | `list(string)` | — | Identifiers allowed/blocked: CIDRs (`IPV4`/`IPV6`), VPCE IDs, LinkIDs, PSC IDs, `host:port` destinations, or compute pool names/`ALL`. Sent as a set — order is irrelevant. |
| `comment` | `string` | `null` | Free-form description. |

## Outputs

| Name | Description |
|---|---|
| `network_rule_fully_qualified_names` | Map of key => fully qualified name (quoted form). Feed into `snowflake/network-policy`'s `allowed_network_rule_list` / `blocked_network_rule_list`. |
| `network_rule_ids` | Map of key => Terraform provider ID (quoted FQN, used for imports). |

## Example

```hcl
network_rules = {
  "office" = {
    database   = "DB_SECURITY"
    schema     = "NETWORK"
    name       = "RULE_OFFICE"
    type       = "IPV4"
    mode       = "INGRESS"
    value_list = ["203.0.113.0/24"]
  }
  "api_egress" = {
    database   = "DB_SECURITY"
    schema     = "NETWORK"
    name       = "RULE_API_EGRESS"
    type       = "HOST_PORT"
    mode       = "EGRESS"
    value_list = ["api.example.com:443"]
    comment    = "Outbound API calls"
  }
}
```

## Notes

- `database`, `schema`, `name`, `type` and `mode` force replacement when changed;
  `value_list` and `comment` update in place. Unassign the rule from network
  policies before dropping it — the provider does not unassign automatically.
- The module validates enums and the documented compatibility rules only. Value
  syntax (CIDR ranges, `host:port` formats, VPCE/LinkID/PSC identifier shapes)
  and the remaining mode/type combinations are validated by the provider/Snowflake
  at apply.
- Rules do not enforce anything by themselves. `INGRESS` for internal stages
  requires the account parameter `ENFORCE_NETWORK_RULES_FOR_INTERNAL_STAGES`
  (IPv6 ingress never protects internal stages); managed storage volumes use
  the separate `SNOWFLAKE_MANAGED_STORAGE_VOLUME` mode with `TYPE = AWSVPCEID`,
  gated by `ENFORCE_NETWORK_RULES_FOR_SNOWFLAKE_MANAGED_STORAGE_VOLUME`.
  `INTERNAL_STAGE` is its own mode for internal-stage traffic and requires
  `TYPE = AWSVPCEID` plus `ENFORCE_NETWORK_RULES_FOR_INTERNAL_STAGES`.
  Snowflake Postgres rules use `POSTGRES_INGRESS` / `POSTGRES_EGRESS` with
  `TYPE = IPV4`.

## Import

Import ID is the quoted schema-object name:

```shell
terraform import 'snowflake_network_rule.network_rule["office"]' '"DB_SECURITY"."NETWORK"."RULE_OFFICE"'
```
