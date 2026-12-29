# snowflake/security-integration

Map-keyed module for Snowflake security integrations. Each entry creates one
typed resource selected by `type`:

| `type` | Resource |
|---|---|
| `SAML2` | `snowflake_saml2_integration` |
| `SCIM` | `snowflake_scim_integration` |
| `OAUTH_CUSTOM` | `snowflake_oauth_integration_for_custom_clients` |
| `OAUTH_PARTNER` | `snowflake_oauth_integration_for_partner_applications` |
| `EXTERNAL_OAUTH` | `snowflake_external_oauth_integration` |

The type-specific settings live in the nested block matching `type` (`saml2`,
`scim`, `oauth_custom`, `oauth_partner`, `external_oauth`).

Requires the `snowflake` provider (`snowflakedb/snowflake`, Terraform-only —
OpenTofu is not tested against it) version 2.19.0 or newer
(`allowed_roles_list` was added in 2.19.0); configure it at the consumer unit
level.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `security_integrations` | `any` (must be a map/object) | `{}` | Map of security integrations keyed by an arbitrary stable unique ID; lists are rejected because reordering would change resource addresses. |

Unknown top-level or nested fields are rejected by validation rather than
silently discarded (the variable is typed `any`, requires the outer map/object
shape, and validates the allowed key sets per type). The module validates
allowed keys and common scalar/list fields; nested attribute types are enforced
by the provider schema. Plan-time validation: `type` is one of the five values
above (case-insensitive);
`name` is non-empty, contains none of `"`, `|`, `.`, and integration names are
unique account-wide case-insensitively; exactly one nested block is set and it
matches `type`; `enabled` is required for `SCIM`/`EXTERNAL_OAUTH` and optional
for the others (unset falls back to Snowflake's default); all typed rules in
the block tables below are enforced.

### Common attributes

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Integration identifier, unique in the account. |
| `type` | `string` | — | Discriminator: `SAML2`, `SCIM`, `OAUTH_CUSTOM`, `OAUTH_PARTNER`, `EXTERNAL_OAUTH`. |
| `comment` | `string` | `null` | Free-form description. |
| `enabled` | `bool` | `null` | Active state. Required for `SCIM` and `EXTERNAL_OAUTH`; tri-state (unset ⇒ Snowflake default) for `SAML2`/OAuth. |

### `saml2` block

| Attribute | Type | Default | Description |
|---|---|---|---|
| `provider` | `string` | — | `OKTA`, `ADFS`, or `CUSTOM` (case-insensitive). |
| `issuer` | `string` | — | IdP EntityID / issuer. |
| `sso_url` | `string` | — | IdP SSO URL. |
| `x509_cert` | `string` | — | IdP signing certificate as single-line padded base64 without `-----BEGIN/END CERTIFICATE-----` markers or newlines. Sensitive in the provider. |
| `enable_sp_initiated` | `bool` | `null` | Show the Log In With button on the login page. |
| `force_authn` | `bool` | `null` | Force re-authentication at the IdP. |
| `sign_request` | `bool` | `null` | Sign SAML requests. |
| `requested_nameid_format` | `string` | `null` | One of the seven exact URN values, case-sensitive (e.g. `urn:oasis:names:tc:SAML:1.1:nameid-format:emailAddress`). |
| `post_logout_redirect_url` | `string` | `null` | Redirect endpoint after logout. |
| `snowflake_acs_url` | `string` | `null` | Snowflake ACS URL (use hyphens instead of underscores in account names for Okta). |
| `snowflake_issuer_url` | `string` | `null` | Snowflake SP EntityID/issuer URL. |
| `sp_initiated_login_page_label` | `string` | `null` | Label shown after the Log In With button. |
| `allowed_user_domains` | `list(string)` | `null` | Email domains that may authenticate (requires identifier-first logins). |
| `allowed_email_patterns` | `list(string)` | `null` | Regexes matching email addresses that may authenticate (requires identifier-first logins). |

### `scim` block

| Attribute | Type | Default | Description |
|---|---|---|---|
| `client` | `string` | — | SCIM client: `OKTA`, `AZURE`, or `GENERIC` (case-insensitive). |
| `run_as_role` | `string` | — | Role owning imported users/roles (case-sensitive except the legacy generic/okta/aad names). Existing role required. |
| `network_policy` | `string` | `null` | Existing network policy controlling SCIM traffic. |
| `sync_password` | `bool` | `null` | Sync passwords from an Okta SCIM client; must be omitted for `AZURE`. |

### `oauth_custom` block

| Attribute | Type | Default | Description |
|---|---|---|---|
| `client_type` | `string` | — | `PUBLIC` or `CONFIDENTIAL` (case-insensitive). |
| `redirect_uri` | `string` | — | OAuth redirect URI. Sensitive in the provider. |
| `allow_non_tls_redirect_uri` | `bool` | `null` | Allow a non-TLS redirect URI. |
| `enforce_pkce` | `bool` | `null` | Require PKCE. |
| `issue_refresh_tokens` | `bool` | `null` | Allow refresh tokens. Required `true` when `refresh_token_validity` is set. |
| `refresh_token_validity` | `number` | `null` | Refresh-token lifetime in seconds (>= 0). |
| `use_secondary_roles` | `string` | `null` | `IMPLICIT` or `NONE` (case-insensitive). |
| `pre_authorized_roles_list` | `list(string)` | `null` | Roles users need not explicitly consent to. |
| `allowed_roles_list` | `list(string)` | `null` | Roles users may explicitly consent to. Requires `use_secondary_roles` omitted (Snowflake default NONE) or exact uppercase `"NONE"`. |
| `blocked_roles_list` | `list(string)` | `null` | Roles users cannot consent to. |
| `network_policy` | `string` | `null` | Existing network policy controlling token exchange traffic. |
| `client_rsa_public_key` / `client_rsa_public_key_2` | `string` | `null` | RSA public keys as single-line padded base64 without PEM markers. External changes are not detected. |

### `oauth_partner` block

| Attribute | Type | Default | Description |
|---|---|---|---|
| `client` | `string` | — | `LOOKER`, `TABLEAU_DESKTOP`, or `TABLEAU_SERVER` (case-insensitive). |
| `redirect_uri` | `string` | `null` | Required for `LOOKER`; must be omitted for other clients. Sensitive in the provider. |
| `issue_refresh_tokens` | `bool` | `null` | Allow refresh tokens. Required `true` when `refresh_token_validity` is set. |
| `refresh_token_validity` | `number` | `null` | Refresh-token lifetime in seconds (>= 0). |
| `use_secondary_roles` | `string` | `null` | `IMPLICIT` or `NONE` (case-insensitive). |
| `allowed_roles_list` | `list(string)` | `null` | Same `NONE` rule as `oauth_custom`. |
| `blocked_roles_list` | `list(string)` | `null` | Roles users cannot consent to. |

### `external_oauth` block

| Attribute | Type | Default | Description |
|---|---|---|---|
| `type` | `string` | — | `OKTA`, `AZURE`, `PING_FEDERATE`, or `CUSTOM` (case-insensitive). |
| `issuer` | `string` | — | OAuth 2.0 authorization server URL. |
| `snowflake_user_mapping_attribute` | `string` | — | `LOGIN_NAME` or `EMAIL_ADDRESS` (case-insensitive). |
| `token_user_mapping_claim` | `list(string)` | — | Non-empty claim names used to map tokens to Snowflake users. |
| `any_role_mode` | `string` | `null` | `DISABLE`, `ENABLE`, or `ENABLE_FOR_PRIVILEGE` (case-insensitive). |
| `audience_list` | `list(string)` | `null` | Additional accepted token audiences. |
| `jws_keys_url` | `list(string)` | `null` | Up to 3 key/certificate URLs. Mutually exclusive with RSA keys; **exactly one of `jws_keys_url` or primary `rsa_public_key` is required**. |
| `rsa_public_key` / `rsa_public_key_2` | `string` | `null` | Primary and rotation RSA public keys, single-line padded base64 without PEM markers. Key 2 requires key 1. |
| `allowed_roles_list` | `list(string)` | `null` | Roles the client may set as primary; forbidden together with `blocked_roles_list`. |
| `blocked_roles_list` | `list(string)` | `null` | Roles the client may not set; forbidden together with `allowed_roles_list`. |
| `scope_delimiter` | `string` | `null` | Token scope delimiter; allowed only when `external_oauth.type = CUSTOM`. |
| `scope_mapping_attribute` | `string` | `null` | Token claim mapping scope to an account role. |

## Outputs

| Name | Description |
|---|---|
| `security_integration_fully_qualified_names` | Map of key => fully qualified name (quoted form). |
| `security_integration_names` | Map of key => integration name. |
| `security_integration_ids` | Map of key => Terraform provider ID (used for imports). |

## Example

```hcl
security_integrations = {
  "sso_okta" = {
    name   = "INT_SSO_OKTA"
    type   = "SAML2"
    saml2 = {
      provider                = "OKTA"
      issuer                  = "http://www.okta.com/exkexample"
      sso_url                 = "https://example.okta.com/app/example/sso/saml"
      x509_cert               = "MIID...single-line-base64..."
      requested_nameid_format = "urn:oasis:names:tc:SAML:1.1:nameid-format:emailAddress"
    }
  }
  "scim_okta" = {
    name    = "INT_SCIM_OKTA"
    type    = "SCIM"
    enabled = true
    scim = {
      client      = "OKTA"
      run_as_role = "OKTA_PROVISIONER"
    }
  }
  "app_oauth" = {
    name   = "INT_OAUTH_APP"
    type   = "OAUTH_CUSTOM"
    oauth_custom = {
      client_type      = "CONFIDENTIAL"
      redirect_uri     = "https://app.example.com/callback"
      enforce_pkce     = true
      allowed_roles_list = ["ANALYST"]
      use_secondary_roles = "NONE"
    }
  }
}
```

## Notes

- **Changing `type` is a replace across resource addresses.** The same
  account-unique name moves between two independent typed resources; Terraform
  destroys one and creates the other under the same name (creation can collide
  with the still-existing integration or leave a login-interruption window
  depending on ordering). Prefer adding a new key and removing the old key in a
  second apply. Removing `external_oauth.jws_keys_url`, `rsa_public_key`,
  `rsa_public_key_2`, or `scope_mapping_attribute` also forces replacement of
  an external OAuth integration. The provider does not detect external changes
  to an integration's type.
- **Sensitive values.** `saml2.x509_cert` and the OAuth `redirect_uri` fields
  are provider-sensitive attributes. The input map must not be marked
  `sensitive` as a whole because it drives `for_each`; protect Terraform
  state, plan and log access accordingly. Module outputs expose only
  names/FQNs/IDs.
- Certificate and RSA key validation in the module is syntactic only
  (single-line padded base64, no PEM markers/newlines; leading/trailing
  whitespace is trimmed before sending and validation, internal newlines are
  rejected); decoded binary validity and compatibility with Snowflake are
  provider-side. This accepts real DER certificate/public-key base64 bodies
  without trying to decode them as UTF-8 text. `allowed_roles_list`
  is checked against the provider's literal uppercase `NONE` rule when
  `use_secondary_roles` is supplied; omitting `use_secondary_roles` uses
  Snowflake's default `NONE`.
- External OAuth requires exactly one key source (`jws_keys_url` or primary
  `rsa_public_key`); `rsa_public_key_2` is a rotation key alongside key 1.
  `scope_delimiter` is only allowed for `CUSTOM`.
- `blocked_roles_list` in OAuth and external OAuth defaults include
  `ACCOUNTADMIN`, `ORGADMIN` and `SECURITYADMIN` unless the corresponding
  `*_ADD_PRIVILEGED_ROLES_TO_BLOCKED_LIST` account parameter is `FALSE`.
- Provider validation/creation rules and Snowflake account parameters control
  actual login behavior; plan-time checks here mirror the provider's documented
  constraints but do not replace an apply against Snowflake.

## Import

Import ID is the quoted integration name (same for every type):

```shell
terraform import 'snowflake_saml2_integration.saml2["sso_okta"]' '"INT_SSO_OKTA"'
terraform import 'snowflake_scim_integration.scim["scim_okta"]' '"INT_SCIM_OKTA"'
```
