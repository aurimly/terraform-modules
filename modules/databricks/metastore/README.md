# databricks/metastore

Map-keyed module for Unity Catalog metastores, their workspace assignments,
and one default storage credential per metastore. Each entry in `metastores`
creates one `databricks_metastore`; each entry in `assignments` creates one
`databricks_metastore_assignment`; each metastore with `data_access` creates
one `databricks_metastore_data_access`.

Requires the `databricks` provider (`databricks/databricks`) version 1.116.0 or
newer: `external_access_enabled` changes from true to false only work from that
release. Configure the provider at the consumer unit. Metastore creation,
assignments and data access normally use the account-level API; `region` is
required by that API, but is left optional here because workspace-level
providers can infer it.

## Destroy semantics

- Removing a metastore destroys it. With `force_destroy = false` (default) the
  API refuses while catalogs or tables remain; `force_destroy = true` deletes
  the metastore and its contents. That is irreversible.
- Removing an assignment detaches the workspace from the metastore. Destroy
  order matters when UC objects are torn down at the same time; detach the
  workspace only after dependent objects are removed.
- Removing `data_access` deletes the storage credential. Its `force_destroy`
  flag is separate from the metastore's and is passed to the credential delete
  call.
- A failed create can leave the metastore or credential behind with its name
  occupied. Clean up the partial object before retrying.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `metastores` | `map(object)` | `{}` | Metastores keyed by an arbitrary unique ID. |
| `assignments` | `map(object)` | `{}` | Workspace assignments keyed by an arbitrary unique ID. |

Plan-time validation: map keys are non-empty; metastore names are non-empty and
unique case-insensitively; `region`, `storage_root` and `owner` are non-blank
when set; `delta_sharing_scope` is `INTERNAL` or `INTERNAL_AND_EXTERNAL` and is
set together with a positive whole `delta_sharing_recipient_token_lifetime_in_seconds`
(the provider declares reciprocal `RequiredWith`, so scope-only is invalid);
`data_access.provider` is `AWS`, `AZURE` or `GCP` with only that cloud's
declared credential fields; assignment keys are non-empty, `metastore_key`
exists in `metastores`, `workspace_id` is a positive whole number, and no
workspace appears in two assignments.

### `metastores` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Metastore name. Required, non-empty, unique case-insensitively. |
| `region` | `string` | `null` | Cloud region. Required by the account-level API; workspace-level providers may infer it. |
| `storage_root` | `string` | `null` | Managed storage root (`s3://`, `abfss://`, `gs://`). Percent-encode special characters. If omitted, every catalog must set its own root. Changing it forces replacement. |
| `owner` | `string` | `null` | Metastore owner (user, group or service principal). |
| `external_access_enabled` | `bool` | `null` | Allow non-Databricks clients to access entities under the metastore. |
| `delta_sharing_scope` | `string` | `null` | `INTERNAL` or `INTERNAL_AND_EXTERNAL`; must be paired with the lifetime. |
| `delta_sharing_recipient_token_lifetime_in_seconds` | `number` | `null` | Positive whole seconds; required when the scope is set. |
| `delta_sharing_organization_name` | `string` | `null` | Delta Sharing organization name. Set-once: it cannot be removed once set; taint and recreate to clear it. |
| `force_destroy` | `bool` | `false` | Delete the metastore and its contents on destroy. |
| `data_access` | `object` | `null` | Default storage credential; see below. |

### `data_access` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Storage credential name. Required, non-empty. |
| `provider` | `string` | — | `AWS`, `AZURE` or `GCP` (case-insensitive). Selects the credential block. |
| `aws_iam_role_arn` | `string` | `null` | AWS only, required: IAM role Databricks assumes. The role's external ID comes from `data_access_aws_external_ids` after creation, so the trust policy usually needs a second apply. |
| `azure_access_connector_id` | `string` | `null` | Azure only, required: access connector resource ID. |
| `azure_managed_identity_id` | `string` | `null` | Azure only, optional: managed identity resource ID. |
| `is_default` | `bool` | `true` | Set the credential as the metastore's storage-root credential. Leave true unless another component manages the default. |
| `read_only` | `bool` | `null` | Read-only credential. Read-only storage cannot back managed tables. |
| `force_destroy` | `bool` | `false` | Force credential deletion on destroy. |

Only these credential fields are part of the object type. OpenTofu drops
attributes that are not declared during object conversion, so a misspelled or
unsupported field is not rejected at plan time — check the table. Raw secrets
(`azure_service_principal`, `gcp_service_account_key`, `cloudflare_api_token`)
are deliberately not exposed because they would land in Terraform state.
`databricks_gcp_service_account` is created by the provider and takes no
inputs; its generated email is exported.

### `assignments` object

| Attribute | Type | Description |
|---|---|---|
| `metastore_key` | `string` | Key in `metastores`. |
| `workspace_id` | `number` | Numeric Databricks workspace ID. Positive whole number, unique across assignments. |

The assignment is a separate map so its `for_each` keys are always known at
plan; a workspace ID produced by another resource during the same apply is
legal as a value.

## Outputs

| Name | Description |
|---|---|
| `metastore_ids` | Map of metastore key => provider ID. |
| `metastore_global_ids` | Map of metastore key => `<cloud>:<region>:<metastore_id>`. |
| `assignment_ids` | Map of assignment key => `<workspace_id>\|<metastore_id>`. |
| `data_access_ids` | Map of metastore key => `<metastore_id>\|<name>`; only entries with `data_access`. |
| `data_access_aws_external_ids` | Map of metastore key => AWS external ID, for the role trust policy. AWS entries only. |
| `data_access_aws_unity_catalog_iam_arns` | Map of metastore key => Unity Catalog IAM ARN. AWS entries only. |
| `data_access_azure_credential_ids` | Map of metastore key => Azure credential ID. Azure entries only. |
| `data_access_gcp_service_account_emails` | Map of metastore key => Databricks-managed GCP service account email. GCP entries only. |

## Example

```hcl
metastores = {
  "primary" = {
    name         = "primary"
    region       = "us-east-1"
    storage_root = "s3://example-uc-root/metastore"
    data_access = {
      name             = "uc-root"
      provider         = "AWS"
      aws_iam_role_arn = "arn:aws:iam::111111111111:role/example-uc-root"
    }
  }
}

assignments = {
  "workspace-a" = { metastore_key = "primary", workspace_id = 1111111111111111 }
  "workspace-b" = { metastore_key = "primary", workspace_id = 2222222222222222 }
}
```

## Import

| Resource | ID |
|---|---|
| `databricks_metastore` | `<id>` |
| `databricks_metastore_assignment` | `<workspace_id>\|<metastore_id>` |
| `databricks_metastore_data_access` | `<metastore_id>\|<name>` |

## Notes

- One metastore per region is API-enforced. Metastore names must be unique in
  this module's map; an occupied region fails at apply, not at plan.
- A metastore without `storage_root` is valid, but every catalog must then
  carry its own root. A catalog root needs a storage credential or external
  location; this batch does not create external locations or cloud storage
  access, so prepare those first.
- `is_default = false` does not install a storage-root credential, and
  `read_only = true` is not writable storage. Neither proves the metastore can
  create managed tables.
- Moving a workspace between assignment keys replaces the assignment resource;
  the old and new addresses do not have a guaranteed ordering.
- Removing an assignment before dependent UC objects are gone can destroy
  those objects; provider v1.116.0 fixed a related binding bug. Detach a
  workspace only after its catalogs and schemas are removed.
- Existing metastore names/regions and workspace assignments are not checked
  against remote state; an occupied name, region or workspace fails at apply.
- The module uses cross-variable input validation (`assignments.metastore_key`
  against `metastores`); the suite is verified on OpenTofu 1.13.1, and a
  scratch Terraform 1.16 probe accepts cross-variable validation. Map keys and
  `data_access` presence must be known at plan; explicit null map elements are
  outside the contract and surface as conversion errors.
