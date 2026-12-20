# databricks/storage-credential

Map-keyed module for Unity Catalog storage credentials
(`databricks_storage_credential`). Each entry in `storage_credentials` creates
one credential for AWS (IAM role), Azure (access connector managed identity) or
GCP (Databricks-managed service account). Wire the resulting name into
`databricks/external-location` and the generated cloud principals into the
storage bucket policy.

Requires the `databricks` provider (`databricks/databricks`) version 1.88.0 or
newer: `isolation_mode` support lands in 1.48.2, the GCP isolation-mode fix in
1.70.0, and the account-level import ID fix in 1.88.0. The resource supports
account- and workspace-level providers; configure the provider at the consumer
unit.

## Destroy semantics

- Removing a credential entry deletes it. With `force_destroy = false`
  (default) the API refuses while external locations depend on it;
  `force_destroy = true` deletes it regardless of dependents.
- `force_update = false` (default) makes the API refuse updates while
  dependents exist.
- Changing `name` forces creation of a new credential.
- The GCP service-account block is create-only: the provider drops it from
  updates. Recreate the credential to change it.
- A failed create can leave the name occupied. Clean up before retrying.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `storage_credentials` | `map(object)` | `{}` | Storage credentials keyed by an arbitrary unique ID. |

Plan-time validation: map keys and names are non-empty; names are unique
case-insensitively; `provider` is `AWS`, `AZURE` or `GCP` (case-insensitive);
AWS requires a non-blank `aws_iam_role_arn` and rejects Azure fields; AZURE
requires a non-blank `azure_access_connector_id`, allows
`azure_managed_identity_id`, and rejects `aws_iam_role_arn`; GCP accepts none of
the three credential fields; `owner` and `metastore_id` are non-blank when set;
`isolation_mode` is `ISOLATION_MODE_ISOLATED` or `ISOLATION_MODE_OPEN`
(case-insensitive).

### `storage_credentials` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Credential name, unique in the metastore. Required, non-empty. Immutable. |
| `provider` | `string` | — | `AWS`, `AZURE` or `GCP` (case-insensitive). Selects the credential block. |
| `aws_iam_role_arn` | `string` | `null` | AWS only, required: IAM role Databricks assumes. The role trust policy also needs the `external_id` and Unity Catalog IAM ARN returned in outputs. |
| `azure_access_connector_id` | `string` | `null` | Azure only, required: access connector resource ID. |
| `azure_managed_identity_id` | `string` | `null` | Azure only, optional: user-assigned managed identity resource ID. |
| `comment` | `string` | `null` | Free-form description. |
| `owner` | `string` | `null` | Credential owner (user, group or service principal). |
| `read_only` | `bool` | `null` | Usable for read operations only. Read-only storage cannot back managed tables. |
| `skip_validation` | `bool` | `null` | Skip credential validation on save. |
| `force_destroy` | `bool` | `false` | Delete despite dependent external locations. |
| `force_update` | `bool` | `false` | Update despite dependent external locations. |
| `isolation_mode` | `string` | `null` | `ISOLATION_MODE_ISOLATED` or `ISOLATION_MODE_OPEN` (case-insensitive). With a workspace-level provider, isolated also binds the current workspace automatically. |
| `metastore_id` | `string` | `null` | Parent metastore ID. Required with an account-level provider; optional at workspace level, where it must match the assigned metastore when set. |

Only the three declared credential fields are part of the object type. OpenTofu
drops attributes not declared during object conversion, so check the table.
Secret-bearing credential blocks (`azure_service_principal`,
`gcp_service_account_key`, `cloudflare_api_token`) are deliberately not
exposed because their secrets would land in Terraform state. The provider `api`
field is not exposed; the provider infers the API level from its host.
`databricks_gcp_service_account` is created by the provider and takes no
inputs; its generated email is exported.

## Outputs

| Name | Description |
|---|---|
| `storage_credential_ids` | Map of credential key => provider ID (the credential name). |
| `storage_credential_unique_ids` | Map of credential key => Databricks unique storage credential ID. |
| `aws_external_ids` | Map of credential key => AWS external ID for the role trust policy. AWS entries only. |
| `aws_unity_catalog_iam_arns` | Map of credential key => Unity Catalog IAM ARN the role must allow. AWS entries only. |
| `azure_credential_ids` | Map of credential key => Azure credential ID. AZURE entries only. |
| `gcp_service_account_emails` | Map of credential key => Databricks-managed GCP service account email. GCP entries only. |

## Example

```hcl
storage_credentials = {
  "aws-root" = {
    name             = "example-aws-root"
    provider         = "AWS"
    aws_iam_role_arn = "arn:aws:iam::111111111111:role/example-uc-root"
    comment          = "managed by terraform"
  }
  "azure-root" = {
    name                      = "example-azure-root"
    provider                  = "AZURE"
    azure_access_connector_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/example-rg/providers/Microsoft.Databricks/accessConnectors/example-connector"
  }
}
```

## Import

| Provider level | Resource | ID |
|---|---|---|
| Workspace | `databricks_storage_credential` | `<name>` |
| Account | `databricks_storage_credential` | `<metastore_id>\|<name>` |

## Notes

- Creating an AWS credential returns the generated `external_id` and Unity
  Catalog IAM ARN only after apply. The role trust policy usually needs those
  outputs, so a second apply (or a pre-created role) is normal.
- The provider schema only enforces "at least one" credential block; this
  module's `provider` field enforces exactly one supported shape. Multiple
  blocks are not accepted.
- With a workspace-level provider, `isolation_mode = "ISOLATION_MODE_ISOLATED"`
  automatically allows the current workspace (the provider adds the binding
  after create/update). The account-level API path does not add that binding:
  with an account-level provider, arrange the required workspace binding
  yourself.
- Not in this module: external locations, cloud storage bucket policies, and
  the unified `databricks_credential` resource for service credentials.
- Map keys must be known at plan time. Explicit null map elements are outside
  the contract and surface as conversion errors.
