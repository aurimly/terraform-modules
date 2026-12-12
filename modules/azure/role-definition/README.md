# azure/role-definition

Map-keyed module for Azure custom RBAC role definitions. Each entry creates one
`azurerm_role_definition` at subscription or management group scope, with its
permission blocks and assignable scopes. Role assignments are not created here —
hand `role_definition_resource_ids` to `azure/subscription-iam` for subscription
scopes; management-group-scope assignments need a separate scope module.

Requires azurerm >= 5.0.0 (schema verified against 5.16.0).

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `role_definitions` | `map(object)` | `{}` | Map of custom role definitions keyed by an arbitrary unique ID. |

### `role_definitions` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Role name, unique within the tenant; 1–512 characters. Changing it updates in place. Duplicates are rejected at plan time. |
| `scope` | `string` | — | Full ARM ID where the role is stored: `/subscriptions/<guid>` or `/providers/Microsoft.Management/managementGroups/<name>`. Resource group and resource scopes are valid for the provider but outside this module's declared scope. Changing it forces replacement. |
| `description` | `string` | `null` | 1–2048 characters when set. Empty strings are rejected (the provider only checks presence). |
| `role_definition_id` | `string` | `null` | GUID of the role. Azure generates one when omitted; the generated value is immutable and is exported as `role_definition_ids`. Must be a GUID, and must not repeat across entries. Changing it forces replacement. |
| `assignable_scopes` | `list(string)` | `null` | Scopes where the role can be assigned. `null` keeps the provider default `[scope]`. Each entry must not be `/`, must be wildcard-free, and must start with `/subscriptions/` or `/providers/Microsoft.Management/managementGroups/`; at most one management group entry; at most 2000 entries. |
| `permissions` | `list(object)` | — | At least one permission block, and at least one block must allow `actions` or `data_actions`. |

### `permissions` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `actions` | `list(string)` | `[]` | Allowed control-plane actions, e.g. `Microsoft.Compute/virtualMachines/read`. Order-sensitive in state (a provider list). |
| `not_actions` | `list(string)` | `[]` | Excluded control-plane actions. Order-sensitive in state. |
| `data_actions` | `list(string)` | `[]` | Allowed data-plane actions. The provider stores these as a set, so order does not matter. |
| `not_data_actions` | `list(string)` | `[]` | Excluded data-plane actions. The provider stores these as a set, so order does not matter. |

## Outputs

| Name | Description |
|---|---|
| `role_definition_ids` | Map of key => role definition GUID (the `roleDefinitionId`, not a full resource ID). |
| `role_definition_resource_ids` | Map of key => role definition ARM ID. Pass this as `role_definition_id` to `azure/subscription-iam` (subscription scopes) or to a management-group-scope assignment module. |

## Example

```hcl
role_definitions = {
  "platform-reader" = {
    name        = "example-platform-reader"
    scope       = "/subscriptions/00000000-0000-0000-0000-000000000000"
    description = "Read access to platform resource groups"
    permissions = [
      {
        actions = [
          "Microsoft.Resources/subscriptions/resourceGroups/read",
          "Microsoft.Network/virtualNetworks/read",
        ]
      }
    ]
    assignable_scopes = ["/subscriptions/00000000-0000-0000-0000-000000000000"]
  }
  "mg-auditor" = {
    name        = "example-mg-auditor"
    scope       = "/providers/Microsoft.Management/managementGroups/example-platform"
    description = "Read-only audit role at management group scope"
    permissions = [
      {
        actions = [
          "Microsoft.Authorization/*/read",
          "Microsoft.Insights/alertRules/*",
        ]
      }
    ]
  }
}
```

## Notes

- Keys are arbitrary unique identifiers, not role names. Outputs are keyed by
  the same keys; the role's GUID is what ARM references everywhere else.
- **Scope vs assignable scopes.** `scope` is where the role definition object
  lives (subscription or management group). `assignable_scopes` is where it can
  be assigned, defaulting to `[scope]`. The provider recommends setting `scope`
  to the first assignable scope; a narrow definition scope with a broad
  assignable list means the role can be assigned above its home scope but still
  belongs to that subscription or management group.
- **Microsoft Learn custom role limits.** 5,000 custom roles per tenant, 2,000
  assignable scopes per role, at most one management group in `assignable_scopes`,
  no `*` in assignable scopes, no `/` root scope, one wildcard per action
  string, 512-character names, 2048-character descriptions. The module enforces
  all of these at plan time; the provider's `ValidateScopeID` accepts any
  non-empty string, so these are module rules, not provider mirrors.
- **Permissions.** The provider's `actions` and `not_actions` are lists
  (order-sensitive; reordering causes a diff), while `data_actions` and
  `not_data_actions` are sets (order-insensitive). A role must allow something:
  the module rejects `permissions = []` and blocks with only `not_actions` /
  `not_data_actions`.
- **DataActions at management group scope.** Azure does not allow assigning a
  role that contains DataActions at management group scope; the provider and
  module accept the definition, and the assignment fails. Keep data-plane roles
  at subscription scope or below.
- **Delete requires no assignments.** Deleting a custom role that still has
  role assignments fails with `RoleDefinitionHasAssignments` — remove the
  assignments (and wait for the delete to replicate) first.
- **Replacement.** `scope` and `role_definition_id` force replacement; `name`
  and `description` update in place. Replacing a role changes its GUID (unless
  pinned) and breaks existing assignments that reference it.
- Custom roles are tenant-wide objects; `name` must be unique across the tenant,
  not just the subscription. The module rejects duplicates within one call.
- The role definition's Terraform `id` is `{roleDefinitionId}|{scope}` and is
  only used for imports; see `role_definition_resource_ids` for the ARM ID.

## Import

Import by the Terraform-specific ID, `{roleDefinitionId}|{scope}` (note the
literal pipe):

```shell
tofu import 'azurerm_role_definition.role_definition["platform-reader"]' "/subscriptions/00000000-0000-0000-0000-000000000000/providers/Microsoft.Authorization/roleDefinitions/00000000-0000-0000-0000-000000000000|/subscriptions/00000000-0000-0000-0000-000000000000"
```
