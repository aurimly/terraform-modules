# snowflake/password-policy

Map-keyed module for Snowflake password policies plus account- and user-level
attachments. Each `password_policies` entry creates one
`snowflake_password_policy`; `account_attachments` creates one
`snowflake_account_password_policy_attachment`; `user_attachments` creates
`snowflake_user_password_policy_attachment`.

**Provider preview features** for the attachments —
`snowflake_account_password_policy_attachment` and
`snowflake_user_password_policy_attachment` require
`preview_features_enabled = ["snowflake_account_password_policy_attachment_resource", "snowflake_user_password_policy_attachment_resource"]`
in the consumer's `snowflake` provider block when either attachment map is used.
The `snowflake_password_policy` resource itself is stable from v2.18.0.

Requires the `snowflake` provider (`snowflakedb/snowflake`, Terraform-only —
OpenTofu is not tested against it) version 2.18.0 or newer; configure it at the
consumer unit level.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `password_policies` | `map(object)` | `{}` | Map of password policies keyed by an arbitrary unique ID. |
| `account_attachments` | `map(object)` | `{}` | Map of account attachment (at most one entry). |
| `user_attachments` | `map(object)` | `{}` | Map of per-user attachments. |

Plan-time validation: `database`, `schema`, `name` are non-empty and contain
none of `"`, `|`, `.`; `(database, schema, name)` triples are unique
case-insensitively; numeric bounds are `min_length`/`max_length >= 1`,
`min_upper_case_chars`/`min_lower_case_chars`/`min_numeric_chars`/
`min_special_chars`/`min_age_days`/`max_age_days`/`history >= 0`,
`max_retries`/`lockout_time_mins >= 1`; `max_length >= min_length` when both
are set, and `max_length >= min_length + min_upper_case_chars +
min_lower_case_chars` when all four are set (Snowflake defaults may still
reject other combinations); attachment key/name exclusivity, keyed references,
at most one account attachment, and normalized unique `user_name` values hold.

### `password_policies` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `database`, `schema`, `name` | `string` | — | Schema-object identifiers. |
| `comment` | `string` | `null` | Free-form description. |
| `min_length`, `max_length` | `number` | `null` | Minimum / maximum password length (>= 1). |
| `min_upper_case_chars`, `min_lower_case_chars`, `min_numeric_chars`, `min_special_chars` | `number` | `null` | Minimum character-class counts (>= 0). |
| `min_age_days`, `max_age_days` | `number` | `null` | Days before a password can/must change (>= 0; 0 max_age_days means no forced change). |
| `max_retries` | `number` | `null` | Failed attempts before lockout (>= 1). |
| `lockout_time_mins` | `number` | `null` | Lockout duration in minutes (>= 1). |
| `history` | `number` | `null` | Number of previous passwords kept (>= 0). |

Deprecated provider fields `or_replace` and `if_not_exists` are not exposed.

### `account_attachments` entries

| Attribute | Type | Default | Description |
|---|---|---|---|
| `password_policy_key` / `password_policy_name` | `string` | — | Exactly one; keyed entries resolve to `.fully_qualified_name`. At most one entry overall. |

### `user_attachments` entries

| Attribute | Type | Default | Description |
|---|---|---|---|
| `password_policy_key` / `password_policy_name` | `string` | — | Exactly one; keyed entries resolve to `.fully_qualified_name`. |
| `user_name` | `string` | — | User to attach; normalized (trim, strip quotes, case-fold) names must be unique across entries (one password policy per user). |

## Outputs

| Name | Description |
|---|---|
| `password_policy_fully_qualified_names` | Map of key => quoted FQN. |
| `password_policy_names` | Map of key => policy name. |
| `password_policy_ids` | Map of key => Terraform provider ID. |
| `account_password_policy_attachment_ids` | Map of attachment key => provider ID. |
| `user_password_policy_attachment_ids` | Map of attachment key => provider ID. |

## Example

```hcl
password_policies = {
  "corp" = {
    database              = "DB_SECURITY"
    schema                = "GOVERNANCE"
    name                  = "PASSWORD_POLICY_CORP"
    min_length            = 12
    max_length            = 64
    min_upper_case_chars  = 1
    min_lower_case_chars  = 1
    min_numeric_chars     = 1
    min_special_chars     = 1
    max_age_days          = 90
    max_retries           = 5
    lockout_time_mins     = 15
    history               = 5
    comment               = "Corporate password baseline"
  }
}

account_attachments = {
  "account" = {
    password_policy_key = "corp"
  }
}

user_attachments = {
  "svc_bot" = {
    password_policy_key = "corp"
    user_name           = "SVC_BOT"
  }
}
```

## Notes

- **Imports:** policy import ID is `"<database>"."<schema>"."<name>"`. Account
  attachment import ID is the legacy unquoted `DB|SCHEMA|POLICY`; user
  attachment import ID is two-part `"USER"|"DB"."SCHEMA"."POLICY"` (the
  provider docs' pipe example does not match the source). The provider
  password-attachment Read calls do not query Snowflake for the account
  attachment (it only decodes the state ID), and Delete unsets whatever account
  policy is currently set — treat the attachment as exclusive ownership of the
  account-wide password policy and verify state after imports/out-of-band
  changes. User attachments read through `policy_references` and require a
  warehouse (`DEFAULT_WAREHOUSE` or provider `warehouse`).
- `password_policy_*` fields update in place; changing `database`/`schema` or
  changing identifiers may force replacement depending on provider behavior.
- **Account attachment ownership:** the provider warns not to combine
  `snowflake_account_password_policy_attachment` with `snowflake_current_account`
  in the same configuration (unexpected behavior). A password policy cannot be
  dropped while assigned to the account or users; the provider does not
  unassign it automatically — unassign externally managed references before
  dropping the policy.
- Provider preview attachment lifecycle guards run at apply; mocks and
  `tofu validate` do not prove the preview flags are enabled — enable both
  flags at the consumer provider block when using the attachment maps, or apply
  fails.

## Import

```shell
terraform import 'snowflake_password_policy.password_policy["corp"]' '"DB_SECURITY"."GOVERNANCE"."PASSWORD_POLICY_CORP"'
terraform import 'snowflake_account_password_policy_attachment.account["account"]' 'DB_SECURITY|GOVERNANCE|PASSWORD_POLICY_CORP'
terraform import 'snowflake_user_password_policy_attachment.user["svc_bot"]' '"SVC_BOT"|"DB_SECURITY"."GOVERNANCE"."PASSWORD_POLICY_CORP"'
```
