# snowflake/network-policy

Map-keyed module for Snowflake network policies. Each entry creates one
`snowflake_network_policy`.

Requires the `snowflake` provider (`snowflakedb/snowflake`, Terraform-only —
OpenTofu is not tested against it) version 2.0.0 or newer; configure it at the
consumer unit level.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `network_policies` | `map(object)` | `{}` | Map of network policies keyed by an arbitrary unique ID. |

Plan-time validation: `name` is non-empty and contains none of `"`, `|`, `.`;
policy names are unique case-insensitively; `blocked_ip_list` has no blank
entries and no `0.0.0.0/0`; `allowed_ip_list`, `allowed_network_rule_list` and
`blocked_network_rule_list` have no blank entries.

### `network_policies` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Policy identifier, unique in the account. |
| `allowed_ip_list` | `list(string)` | `null` | IPv4 addresses/ranges (CIDR) allowed access. Sent as a set. |
| `blocked_ip_list` | `list(string)` | `null` | IPv4 addresses/ranges denied access. Do not include `0.0.0.0/0` — use `allowed_ip_list` instead. |
| `allowed_network_rule_list` | `list(string)` | `null` | Fully qualified network rule names (quoted form, e.g. from `snowflake/network-rule` `network_rule_fully_qualified_names`). |
| `blocked_network_rule_list` | `list(string)` | `null` | Fully qualified network rule names denied access. |
| `comment` | `string` | `null` | Free-form description. |

## Outputs

| Name | Description |
|---|---|
| `network_policy_fully_qualified_names` | Map of key => fully qualified name (quoted form). |
| `network_policy_names` | Map of key => stored (case-sensitive) policy name. |
| `network_policy_ids` | Map of key => Terraform provider ID. Created policies use the bare name; an imported policy keeps the quoted FQN used at import until renamed, so use `network_policy_names`/`network_policy_fully_qualified_names` for references rather than parsing IDs. |

## Example

```hcl
network_policies = {
  "corp_only" = {
    name                      = "POLICY_CORP_ONLY"
    allowed_ip_list           = ["203.0.113.0/24", "198.51.100.10/32"]
    allowed_network_rule_list = [module.network_rules.network_rule_fully_qualified_names["office"]]
    comment                   = "Office and VPN ingress"
  }
}
```

## Notes

- **Attachments are not wrapped.** The provider's `snowflake_network_policy_attachment`
  is a preview resource with ownership/readback defects (its Read reports
  account-wide state on every attachment for a policy, and its Update/Delete
  unconditionally unsets the account policy), so this module manages only the
  policy definitions. Assign per-user policies through the `snowflake/user`
  module's `network_policy` attribute, and account-wide assignment through
  `snowflake_account_parameter` (outside this module) — or use the preview
  attachment resource directly at your own risk, enabling
  `preview_features_enabled = ["snowflake_network_policy_attachment_resource"]`,
  using the exact stored policy name, and ensuring the applying session's IP is
  allowed by the policy.
- A network policy cannot be dropped while assigned to the account or users;
  the provider does not unassign it automatically. Unassign before destroying.
- External references (consumer-side attachment or account parameter) must use
  the exact `SHOW NETWORK POLICIES` name for policies created outside the
  provider; policies created by this module are created quoted, so
  `network_policy_names` matches the stored name.
- Provider limitation: changes in `allowed_network_rule_list` and
  `blocked_network_rule_list` do not cause diff output in `show_output` /
  `describe_output`.
- IP/CIDR syntax and existence of referenced network rules are validated by
  Snowflake at apply. Applying a global account policy requires the applying
  session's IP to be allowed by that policy.

## Import

Import ID is the quoted policy name:

```shell
terraform import 'snowflake_network_policy.network_policy["corp_only"]' '"POLICY_CORP_ONLY"'
```
