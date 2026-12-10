# akamai/iam

Map-keyed module for Akamai IAM: groups, roles, users, API clients, CIDR
blocks, the account IP allowlist, and blocked-user property sets. Users and
API clients reference in-module groups and roles by key, or carry raw IDs.
Group nesting and role grants take raw IDs: a `for_each` resource cannot
reference its own instances (see Behavior notes).

Researched against provider 12.x source; the `required_providers` floor
stays the repo-wide akamai `>= 12.0.0`.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `groups` | `map(object)` | `{}` | IAM groups keyed by an arbitrary stable ID. |
| `roles` | `map(object)` | `{}` | Custom IAM roles keyed by an arbitrary stable ID. |
| `users` | `map(object)` | `{}` | IAM users keyed by an arbitrary stable ID. |
| `api_clients` | `map(object)` | `{}` | IAM API clients keyed by an arbitrary stable ID. |
| `cidr_blocks` | `map(object)` | `{}` | CIDR blocks keyed by an arbitrary stable ID. |
| `ip_allowlist` | `object` | `null` | Account IP allowlist switch; null leaves it unmanaged. |
| `blocked_user_properties` | `map(object)` | `{}` | Blocked-property sets keyed by an arbitrary stable ID. |

### `groups` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Group name. |
| `parent_group_id` | `number` | — | Raw parent group ID (the account root group ID for a top-level group). |

### `roles` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Role name. |
| `description` | `string` | — | Role description. |
| `granted_roles` | `list(number)` | `[]` | Raw role IDs granted to this role. Akamai expects at least one at create. |

### `users` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `first_name` | `string` | — | First name. |
| `last_name` | `string` | — | Last name. |
| `email` | `string` | — | Email/login. Effectively immutable — a change is an API error. |
| `country` | `string` | — | Country value from the account's supported-countries list (Akamai's examples use `USA`). |
| `phone` | `string` | `null` | Primary phone. |
| `enable_tfa` | `bool` | `false` | Allow TFA. Mutually exclusive with `enable_mfa`. |
| `enable_mfa` | `bool` | `false` | Allow MFA. Mutually exclusive with `enable_tfa`. |
| `auth_grants` | `list(object)` | `null` | Structured grants; exactly one of `auth_grants` / `auth_grants_json`. |
| `auth_grants_json` | `string` | `null` | Raw provider JSON escape hatch; must be a non-empty JSON array. |
| `contact_type` | `string` | `null` | Contact type. |
| `job_title` | `string` | `null` | Job title. |
| `time_zone` | `string` | `null` | Time zone. |
| `secondary_email` | `string` | `null` | Secondary email. |
| `mobile_phone` | `string` | `null` | Mobile phone. |
| `address` | `string` | `null` | Street address. |
| `city` | `string` | `null` | City. |
| `state` | `string` | `null` | State. |
| `zip_code` | `string` | `null` | ZIP code. |
| `preferred_language` | `string` | `null` | Preferred language. |
| `session_timeout` | `number` | `null` | Session timeout in seconds. |
| `lock` | `bool` | `false` | Lock the account. |
| `password` | `string` | `null` | Initial password; sensitive, stored in state, and not read back. |
| `user_notifications` | `object` | `null` | Notification settings (see below). |

#### `auth_grants` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `group_key` | `string` | `null` | Key of an in-module group. Exactly one of `group_key` / `group_id`. |
| `group_id` | `number` | `null` | Raw group ID. |
| `role_key` | `string` | `null` | Key of an in-module role. At most one of `role_key` / `role_id`; omitted leaves the default role (unassigned or cascaded from a parent group) per the Akamai API — untested against the live API. |
| `role_id` | `number` | `null` | Raw role ID. |
| `is_blocked` | `bool` | `false` | Blocks the user's access to the group (provider field). |
| `sub_grants` | `list(object)` | `null` | One nesting level, same fields without `sub_grants`. |

#### `user_notifications` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `enable_email_notifications` | `bool` | — | Email notifications on/off. |
| `password_expiry` | `bool` | — | Password-expiry notifications. |
| `proactive` | `list(string)` | — | Products for service-issue notifications. |
| `upgrade` | `list(string)` | — | Products for upgrade notifications. |
| `api_client_credential_expiry_notification` | `bool` | `false` | API-client credential-expiry notifications. |
| `new_user_notification` | `bool` | `true` | Notify group admins when the user creates users. |

### `api_clients` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `client_name` | `string` | — | Client name. Cannot be changed in place (the provider errors on update); remove and re-create. |
| `client_type` | `string` | — | `CLIENT` or `USER_CLIENT`. |
| `authorized_users` | `list(string)` | — | Exactly one existing user name. The module passes a string, so there is no dependency edge. |
| `client_description` | `string` | `null` | Description. |
| `allow_account_switch` | `bool` | `false` | Allow account switching. |
| `can_auto_create_credential` | `bool` | `false` | Allow creating credentials for new clients. |
| `notification_emails` | `list(string)` | `[]` | Credential-expiry notification recipients. |
| `lock` | `bool` | `false` | Lock the client. The client cannot be changed while locked. |
| `group_access` | `object` | — | Required by the provider. |
| `api_access` | `object` | — | Required by the provider. |
| `purge_options` | `object` | `null` | Fast Purge access. Required when `all_accessible_apis = true`. |
| `ip_acl` | `object` | `null` | IP allowlist restriction. |
| `credential` | `object` | `{}` | Credential settings; the provider requires the block. |

`group_access` takes `clone_authorized_user_groups` (required) and `groups`
(optional). `groups` entries take exactly one of `group_key` / `group_id`
and exactly one of `role_key` / `role_id`, plus one optional nesting level
of `sub_groups` with the same fields.

`api_access` takes `all_accessible_apis` (required) and `apis` (optional
list of `{ api_id = number, access_level = string }`); `access_level` is one
of `READ-ONLY`, `READ-WRITE`, `CREDENTIAL-READ-ONLY`, or
`CREDENTIAL-READ-WRITE`.

`purge_options` takes `can_purge_by_cache_tag`, `can_purge_by_cp_code`, and
`cp_code_access { all_current_and_new_cp_codes, cp_codes }`.

`ip_acl` takes `cidr` (list) and `enable`.

`credential` takes `description`, `expires_on` (RFC3339), and `status`
(`ACTIVE` or `INACTIVE`).

### `cidr_blocks` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `cidr_block` | `string` | — | IP or CIDR range. |
| `enabled` | `bool` | — | Enable the block. |
| `comments` | `string` | `null` | Free-form comments. |

### `blocked_user_properties` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `user_key` | `string` | `null` | Key of an in-module user. Exactly one of `user_key` / `identity_id`. |
| `identity_id` | `string` | `null` | Raw identity ID. |
| `group_key` | `string` | `null` | Key of an in-module group. Exactly one of `group_key` / `group_id`. |
| `group_id` | `number` | `null` | Raw group ID. |
| `property_ids` | `list(number)` | — | Property IDs to block; at least one. |

## Outputs

| Name | Description |
|---|---|
| `group_ids` | Group IDs keyed like `groups`. |
| `role_ids` | Role IDs keyed like `roles`. |
| `user_identity_ids` | User identity IDs keyed like `users`. |
| `user_names` | Computed login names keyed like `users`. |
| `api_client_ids` | API client IDs keyed like `api_clients`. |
| `api_client_credentials` | Client token/secret, access token, and base URL per client. Sensitive. |
| `cidr_block_ids` | CIDR block IDs keyed like `cidr_blocks`. |
| `ip_allowlist_enabled` | Allowlist switch, or null when unmanaged. |
| `blocked_user_property_ids` | Blocked-property set IDs keyed like `blocked_user_properties`. |

## Provider

Requires `akamai/akamai >= 12.0.0` and Terraform/OpenTofu `>= 1.9.0` (the
module uses cross-variable validation). Configure the provider at the
consumer unit level; this module does not declare a `provider` block.

## Behavior notes

- **No in-module group nesting.** A `for_each` resource cannot reference its
  own instances, so `parent_group_id` is a raw ID. The same shape in
  `modules/github/team` (`parent_team_key`) is reported as a separate bug.
- **Auth grants.** Structured grants compose the provider's
  `auth_grants_json`; the provider normalizes and sorts it on read, so the
  state string need not equal the config. Key-based group/role references
  create destroy edges; raw IDs have no edge. A role-less grant omits
  `roleId`; the Akamai API leaves the default role (unassigned or cascaded
  from a parent group). This is untested against the live API — use
  `auth_grants_json` with `roleId` null if the API rejects the omission. The
  module's JSON shape check is a partial mirror — the provider rejects
  non-array JSON the module can let through.
- **Roles.** `granted_roles` are raw IDs and Akamai expects at least one at
  create; an empty list may be rejected at apply.
- **Users.** Email changes are an API error (replace or import). `password`
  is sensitive, stored in state, and cannot be cleared once set; the provider
  does not read it back. `enable_tfa` and `enable_mfa` are mutually
  exclusive. `user_notifications` is rendered only when set; the provider
  fills its documented defaults otherwise.
- **API clients.** The provider requires `group_access`, `api_access`, and
  `credential`. `all_accessible_apis = true` requires `purge_options`.
  `purge_options` together with explicit `groups` makes the provider call
  `ListAllowedCPCodes` during plan with the planned group/role IDs; in-module
  IDs are unknown on a first plan, so that combination fails with
  `GroupID cannot be blank`. Use `clone_authorized_user_groups = true` (no
  groups) with `purge_options`, or literal/imported group IDs. With known
  IDs, that shape also needs real credentials at plan time. `purge_options`
  with an explicit `apis` list is valid only when the list contains a CCU
  API (provider check at plan). `sub_groups` is one nesting level here (the
  provider supports 50). `USER_CLIENT` requires `allow_account_switch =
  true` per the Akamai API. A locked client cannot be changed. The
  authorized user must already exist — the module passes the name as a
  string and creates no dependency edge. Client credentials are exposed only
  through the sensitive `api_client_credentials` output.
- **IP allowlist.** Singleton and account-wide. Enabling it with an
  incomplete CIDR set cuts API access; set it last and keep an out-of-band
  path.
- **Blocked properties.** Create fails when the server already has blocks —
  import first. Destroy removes the resource from state only; it does not
  unblock the properties (provider behavior).
- **No `prevent_destroy`.** IAM has no single top-level asset; every map is
  independent. Deleting a group requires it to be empty of users, subgroups,
  and other resources.

## Import

- User: `<identity_id>`
- Role: `<role_id>`
- Group: `<group_id>`
- API client: `<client_id>` (the client must have a credential)
- CIDR block: `<cidr_block_id>`
- IP allowlist: any non-empty string (the status is fetched; the ID is ignored)
- Blocked properties: `<identity_id>:<group_id>`

## Example

```hcl
module "iam" {
  source = "git::ssh://git@github.com/aurimly/terraform-modules.git//modules/akamai/iam?ref=v2.84.0"

  groups = {
    root = {
      name            = "example-root"
      parent_group_id = 1
    }
    engineering = {
      name            = "example-engineering"
      parent_group_id = 12345
    }
  }

  roles = {
    operator = {
      name          = "example-operator"
      description   = "Delivery operator"
      granted_roles = [67890]
    }
  }

  users = {
    jane = {
      first_name = "Jane"
      last_name  = "Doe"
      email      = "jane@example.com"
      country    = "US"
      auth_grants = [
        {
          group_key = "engineering"
          role_key  = "operator"
        }
      ]
    }
  }

  api_clients = {
    ci = {
      client_name      = "example-ci"
      client_type      = "CLIENT"
      authorized_users = ["jane@example.com"]
      group_access = {
        clone_authorized_user_groups = false
        groups = [
          {
            group_key = "engineering"
            role_key  = "operator"
          }
        ]
      }
      api_access = {
        all_accessible_apis = false
        apis = [
          {
            api_id       = 12345
            access_level = "READ-ONLY"
          }
        ]
      }
    }
  }
}
```

A Fast Purge client uses `clone_authorized_user_groups = true` (no explicit
groups) together with `purge_options`; explicit in-module groups cannot feed
`purge_options` on a first plan (see Behavior notes).
