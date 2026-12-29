# snowflake/session-policy

Map-keyed module for Snowflake session policies plus account- and user-level
attachments. Each `session_policies` entry creates one `snowflake_session_policy`;
`account_attachments` entries create
`snowflake_account_session_policy_attachment` (account-wide, all person users,
or all service users); `user_attachments` entries create
`snowflake_user_session_policy_attachment`.

Requires the `snowflake` provider (`snowflakedb/snowflake`, Terraform-only —
OpenTofu is not tested against it) version 2.20.0 or newer: the scoped account
attachment fields (`for_all_person_users`, `for_all_service_users`) first
appear in 2.20.0 (resources were promoted in 2.18.0). Configure the provider at
the consumer unit level.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `session_policies` | `map(object)` | `{}` | Map of session policies keyed by an arbitrary unique ID. |
| `account_attachments` | `map(object)` | `{}` | Map of account-level attachments keyed by an arbitrary unique ID. |
| `user_attachments` | `map(object)` | `{}` | Map of per-user attachments keyed by an arbitrary unique ID. |

Plan-time validation: identifiers are non-empty and contain none of `"`, `|`,
`.`; `(database, schema, name)` triples are unique case-insensitively; account
attachments require an explicit `scope` in `ACCOUNT`/`PERSON_USERS`/`SERVICE_USERS`;
idle timeouts are >= 1; each secondary-role block sets exactly one of `all = true`,
`none = true`, or a non-empty `roles` list without blank entries (explicit
`false` rejected; omitted block is fine); attachment key/name exclusivity,
keyed references, flag/scope rules and normalized unique user names hold.

### `session_policies` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `database`, `schema`, `name` | `string` | — | Schema-object identifiers. |
| `comment` | `string` | `null` | Free-form description. |
| `session_idle_timeout_mins` | `number` | `null` | Idle timeout for clients/programmatic clients (>= 1 minute). |
| `session_ui_idle_timeout_mins` | `number` | `null` | Idle timeout for Snowsight (>= 1 minute). |
| `allowed_secondary_roles` | `object` | `null` | `{ all, none, roles }` — exactly one branch; `roles` is a list of account role identifiers. |
| `blocked_secondary_roles` | `object` | `null` | `{ all, none, roles }` — same exclusive branches; blocked roles take precedence over allowed ones. |

### `account_attachments` entries

| Attribute | Type | Default | Description |
|---|---|---|---|
| `session_policy_key` / `session_policy_name` | `string` | — | Exactly one; keyed entries resolve to `.fully_qualified_name`. |
| `scope` | `string` | — | Required target: `ACCOUNT` (account-wide), `PERSON_USERS`, or `SERVICE_USERS` (case-insensitive). The explicit scope prevents a typo from silently widening to account-wide. |

Scopes (`ACCOUNT`, `PERSON_USERS`, `SERVICE_USERS`) must be unique across
`account_attachments` — Snowflake allows one policy per scope.

### `user_attachments` entries

| Attribute | Type | Default | Description |
|---|---|---|---|
| `session_policy_key` / `session_policy_name` | `string` | — | Exactly one; keyed entries resolve to `.fully_qualified_name`. |
| `user_name` | `string` | — | User to attach; normalized (trim, strip quotes, case-fold) names must be unique across entries — one session policy per user. |

## Outputs

| Name | Description |
|---|---|
| `session_policy_fully_qualified_names` | Map of key => quoted FQN. |
| `session_policy_names` | Map of key => policy name. |
| `session_policy_ids` | Map of key => Terraform provider ID. |
| `account_session_policy_attachment_ids` | Map of attachment key => provider ID (`"db"."schema"."policy"\|<SCOPE>`). |
| `user_session_policy_attachment_ids` | Map of attachment key => provider ID (`"USER"\|"db"."schema"."policy"`). |

## Example

```hcl
session_policies = {
  "short_idle" = {
    database                     = "DB_SECURITY"
    schema                       = "GOVERNANCE"
    name                         = "SESSION_POLICY_SHORT"
    session_idle_timeout_mins    = 30
    session_ui_idle_timeout_mins = 60
    allowed_secondary_roles = {
      roles = ["ANALYST", "REPORTING"]
    }
    comment = "Short idle session baseline"
  }
}

account_attachments = {
  "account_wide" = {
    session_policy_key = "short_idle"
    scope              = "ACCOUNT"
  }
  "service_users" = {
    session_policy_key = "short_idle"
    scope              = "SERVICE_USERS"
  }
}

user_attachments = {
  "svc_bot" = {
    session_policy_key = "short_idle"
    user_name          = "SVC_BOT"
  }
}
```

## Notes

- **Imports and read behavior:** policy import ID is
  `"<database>"."<schema>"."<name>"`. Account attachment import ID is two-part
  `"db"."schema"."policy"|<SCOPE>` with scope in `ACCOUNT`, `PERSON_USERS`,
  `SERVICE_USERS` (the provider falls back to `ACCOUNT` for an unknown/missing
  scope and matches by scope, not supplied policy name — verify imported
  state). User attachment import ID is
  `"USER"|"db"."schema"."policy"`. User session attachments read through
  `policy_references` and require a warehouse (`DEFAULT_WAREHOUSE` or provider
  `warehouse`).
- Account attachment scope is explicit and required (`ACCOUNT`, `PERSON_USERS`,
  `SERVICE_USERS`); scopes must be unique across the map. The provider treats
  the underlying `for_all_person_users`/`for_all_service_users` flags as
  ForceNew; an explicit scope prevents a typo from silently making an
  attachment account-wide.
- `session_idle_timeout_mins = 0` or negative is rejected (provider requires
  >= 1). Role names and account policy compatibility are validated by
  Snowflake at apply.
- The provider reads external changes on attachments through `SHOW SESSION
  POLICIES` target scopes; after out-of-band changes, plan and verify state.
- **Account attachment ownership:** the provider warns not to combine
  `snowflake_account_session_policy_attachment` with `snowflake_current_account`
  in the same configuration (unexpected behavior). Unassign references before
  dropping a session policy used outside this module.

## Import

```shell
terraform import 'snowflake_session_policy.session_policy["short_idle"]' '"DB_SECURITY"."GOVERNANCE"."SESSION_POLICY_SHORT"'
terraform import 'snowflake_account_session_policy_attachment.account["account_wide"]' '"DB_SECURITY"."GOVERNANCE"."SESSION_POLICY_SHORT"|ACCOUNT'
terraform import 'snowflake_user_session_policy_attachment.user["svc_bot"]' '"SVC_BOT"|"DB_SECURITY"."GOVERNANCE"."SESSION_POLICY_SHORT"'
```
