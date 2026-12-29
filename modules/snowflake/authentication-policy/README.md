# snowflake/authentication-policy

Map-keyed module for Snowflake authentication policies plus account- and
user-level attachments. Each `authentication_policies` entry creates one
`snowflake_authentication_policy`; `account_attachments` entries create
`snowflake_account_authentication_policy_attachment` (account-wide, all person
users, or all service users); `user_attachments` entries create
`snowflake_user_authentication_policy_attachment`.

Requires the `snowflake` provider (`snowflakedb/snowflake`, Terraform-only —
OpenTofu is not tested against it) version 2.23.0 or newer:
`pat_policy.blocked_roles_list` and
`pat_policy.require_role_restriction_for_person_users` were added in 2.23.0
(and the account/user attachments were promoted in 2.21.0). Configure the
provider at the consumer unit level.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `authentication_policies` | `map(object)` | `{}` | Map of authentication policies keyed by an arbitrary unique ID. |
| `account_attachments` | `map(object)` | `{}` | Map of account-level attachments keyed by an arbitrary unique ID. |
| `user_attachments` | `map(object)` | `{}` | Map of per-user attachments keyed by an arbitrary unique ID. |

Plan-time validation: identifiers are non-empty and contain none of `"`, `|`,
`.`; `client_types` may be an empty list (treated as unset by the validation
rules); account attachments require an explicit `scope` in
`ACCOUNT`/`PERSON_USERS`/`SERVICE_USERS`; `(database, schema, name)` triples are unique case-insensitively;
top-level enum values are case-insensitive while `mfa_policy.allowed_methods`
and `workload_identity_policy.allowed_providers` require exact uppercase values
(the provider's nested sets are case-sensitive); list inputs other than
`client_types` are non-empty without blank entries; `client_policy` client types are unique and valid (16
provider values); `client_policy` requires `client_types` unset/empty or
containing `ALL`/`DRIVERS`; `mfa_enrollment = REQUIRED` requires non-empty explicit
`client_types` to include `SNOWFLAKE_UI`/`ALL` (omitted or empty `client_types`
uses the Snowflake default); non-empty `security_integrations` requires
`authentication_methods` unset or containing `SAML`/`OAUTH`/`ALL`;
`mfa_policy`/`pat_policy`/`workload_identity_policy` must set at least one
field (module policy for workload identity; provider enforces it for the other
two); expiries are >= 1; attachment key/name exclusivity, keyed references,
scope rules and normalized user uniqueness hold.

### `authentication_policies` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `database`, `schema`, `name` | `string` | — | Schema-object identifiers. |
| `comment` | `string` | `null` | Free-form description. |
| `authentication_methods` | `list(string)` | `null` | `ALL`, `SAML`, `PASSWORD`, `OAUTH`, `KEYPAIR`, `PROGRAMMATIC_ACCESS_TOKEN`, `WORKLOAD_IDENTITY`. |
| `mfa_enrollment` | `string` | `null` | `REQUIRED`, `REQUIRED_PASSWORD_ONLY`, `OPTIONAL`. |
| `client_types` | `list(string)` | `null` | `ALL`, `SNOWFLAKE_UI`, `DRIVERS`, `SNOWSQL`, `SNOWFLAKE_CLI`. |
| `security_integrations` | `list(string)` | `null` | Associated security integration names (effective only with `SAML`/`OAUTH`/`ALL`). |
| `client_policy` | `list(object)` | `null` | List of `{ client_type, minimum_version }` (16 driver/client values); list not map because it mirrors an unordered provider set and order is not referenced downstream. |
| `mfa_policy` | `object` | `null` | `{ allowed_methods, enforce_mfa_on_external_authentication }`; at least one field; `allowed_methods` UPPERCASE `ALL`/`PASSKEY`/`TOTP`/`OTP`/`DUO`; `enforce_mfa_on_external_authentication` `ALL`/`NONE`. |
| `pat_policy` | `object` | `null` | `{ default_expiry_in_days, max_expiry_in_days, require_role_restriction_for_service_users, require_role_restriction_for_person_users, blocked_roles_list, network_policy_evaluation }`; at least one field; expiries >= 1; evaluation `ENFORCED_REQUIRED`/`ENFORCED_NOT_REQUIRED`/`NOT_ENFORCED`. |
| `workload_identity_policy` | `object` | `null` | `{ allowed_providers, allowed_aws_accounts, allowed_azure_issuers, allowed_oidc_issuers }`; at least one field; `allowed_providers` UPPERCASE `ALL`/`AWS`/`AZURE`/`GCP`/`OIDC`. |

### `account_attachments` entries

| Attribute | Type | Default | Description |
|---|---|---|---|
| `authentication_policy_key` / `authentication_policy_name` | `string` | — | Exactly one; a keyed entry resolves to the in-module policy's `.fully_qualified_name`. |
| `scope` | `string` | — | Required target: `ACCOUNT` (account-wide), `PERSON_USERS`, or `SERVICE_USERS` (case-insensitive). The explicit scope prevents a typo from silently widening to account-wide. |

Scopes (`ACCOUNT`, `PERSON_USERS`, `SERVICE_USERS`) must be unique across
`account_attachments` — Snowflake allows one policy per scope.

### `user_attachments` entries

| Attribute | Type | Default | Description |
|---|---|---|---|
| `authentication_policy_key` / `authentication_policy_name` | `string` | — | Exactly one; keyed entries resolve to `.fully_qualified_name`. |
| `user_name` | `string` | — | User to attach; normalized (trim, strip quotes, case-fold) names must be unique across entries — one authentication policy per user. |

## Outputs

| Name | Description |
|---|---|
| `authentication_policy_fully_qualified_names` | Map of key => quoted FQN. |
| `authentication_policy_names` | Map of key => policy name. |
| `authentication_policy_ids` | Map of key => Terraform provider ID. |
| `account_authentication_policy_attachment_ids` | Map of attachment key => provider ID (`"db"."schema"."policy"\|<SCOPE>`). |
| `user_authentication_policy_attachment_ids` | Map of attachment key => provider ID (`"USER"\|"db"."schema"."policy"`). |

## Example

```hcl
authentication_policies = {
  "strict_sso" = {
    database               = "DB_SECURITY"
    schema                 = "GOVERNANCE"
    name                   = "AUTH_POLICY_SSO"
    authentication_methods = ["SAML", "OAUTH"]
    client_types           = ["SNOWFLAKE_UI", "DRIVERS"]
    security_integrations  = ["INT_SSO_OKTA"]
    mfa_enrollment         = "REQUIRED"
    mfa_policy = {
      allowed_methods = ["PASSKEY", "TOTP"]
      enforce_mfa_on_external_authentication = "ALL"
    }
    pat_policy = {
      default_expiry_in_days = 15
      max_expiry_in_days     = 90
      network_policy_evaluation = "ENFORCED_REQUIRED"
    }
  }
}

account_attachments = {
  "account_wide" = {
    authentication_policy_key = "strict_sso"
    scope                     = "ACCOUNT"
  }
  "person_users" = {
    authentication_policy_key = "strict_sso"
    scope                     = "PERSON_USERS"
  }
}

user_attachments = {
  "service_bot" = {
    authentication_policy_key = "strict_sso"
    user_name                 = "SVC_BOT"
  }
}
```

## Notes

- **Import:** the policy import ID is `"<database>"."<schema>"."<name>"`. Default
  import (enforcing mode) populates the MFA, PAT and workload-identity blocks
  from Snowflake; applying a configuration that omits them resets them to
  Snowflake defaults. With `IMPORT_PERMISSIVE_MODE` enabled, block attributes
  are left unset on import. External-change detection for those blocks is via
  `describe_output`; `client_policy` is compared on every refresh. Account
  attachments import as `"db"."schema"."policy"|<SCOPE>` with one scope of
  `ACCOUNT`, `PERSON_USERS`, `SERVICE_USERS` (the provider falls back to
  `ACCOUNT` for an unknown/missing scope and matches by scope rather than the
  supplied policy name — verify imported state). User attachments import as
  `"USER"|"db"."schema"."policy"`.
- **User attachments require a warehouse:** the provider reads user policies
  through `policy_references`, so the provider/user needs a warehouse
  (`DEFAULT_WAREHOUSE` or provider `warehouse`). Same for user session and
  password policy attachments in the other modules.
- **Account attachment ownership:** the provider warns not to combine
  `snowflake_account_authentication_policy_attachment` with
  `snowflake_current_account` in the same configuration (unexpected behavior).
  An authentication policy cannot be dropped while assigned to the account or
  users; the provider does not unassign it automatically — unassign externally
  managed references before dropping the policy.
- Account attachment scope is explicit and required (`ACCOUNT`, `PERSON_USERS`,
  `SERVICE_USERS`); only `scope` selects the target, scopes must be unique
  across the map, and the provider treats the underlying
  `for_all_person_users`/`for_all_service_users` flags as ForceNew.
- The provider's `mfa_enrollment = REQUIRED` behavior assumes Snowsight can
  enroll MFA; the module validates the documented `SNOWFLAKE_UI`/`ALL`
  requirement only when `client_types` is set.
- External changes to `mfa_policy`/`pat_policy`/`workload_identity_policy` can
  still be missed by the provider's describe-based comparison for existing
  resources until the relevant provider versions/behavior; verify plans after
  out-of-band edits.
