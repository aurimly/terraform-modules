# azure/policy

Map-keyed module for Azure Policy custom governance objects: policy
definitions, policy set definitions (initiatives), assignments and
exemptions. Definitions and initiatives are always `policy_type = "Custom"` —
built-ins are read-only in Azure and are referenced by ID when assigning.

Scope handling is explicit: every assignment and exemption carries a
`scope_type` (`management_group`, `subscription` or `resource_group`) used only
to pick the right resource type, plus the full ARM `scope_id`. Dispatch never
parses the ID, so a scope coming from another module can be unknown at plan
time. References between objects in the same call use keys (definition key,
set key, assignment key); references to existing objects use full ARM IDs.

Requires azurerm >= 5.0.0 (schema verified against 5.16.0).

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `policy_definitions` | `map(object)` | `{}` | Map of custom policy definitions keyed by an arbitrary unique ID. |
| `policy_set_definitions` | `map(object)` | `{}` | Map of custom initiatives keyed by an arbitrary unique ID. |
| `policy_assignments` | `map(object)` | `{}` | Map of policy assignments keyed by an arbitrary unique ID. |
| `policy_exemptions` | `map(object)` | `{}` | Map of policy exemptions keyed by an arbitrary unique ID. |

### `policy_definitions` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Definition name, unique within its scope; 1–64 characters, none of `# < > % & : \ ? /`, no trailing period or space. Immutable — changing it forces replacement. |
| `display_name` | `string` | — | 1–128 characters. The provider only requires presence; the module enforces the Learn limit. |
| `policy_rule` | `string` | — | JSON object with `if` and `then` keys, e.g. `jsonencode({...})`. Validated as JSON with both keys. |
| `description` | `string` | `null` | Free text. |
| `mode` | `string` | `"All"` | One of the provider's ten policy modes (case-sensitive); only `All` and `Indexed` are reliably valid for custom definitions. |
| `management_group_id` | `string` | `null` | Management group ID where the definition lives. `null` creates it in the **provider's subscription** — the definition is then usable only by assignments in that subscription. Immutable. |
| `parameters` | `string` | `null` | JSON parameter definitions. Reducing the parameter count forces replacement. |
| `metadata` | `string` | `null` | JSON metadata. |

### `policy_set_definitions` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | 1–64 characters, same character rules as definitions; immutable. |
| `display_name` | `string` | — | 1–128 characters. |
| `description` | `string` | `null` | Free text. |
| `management_group_id` | `string` | `null` | `null` creates the set in the provider's subscription; a management group ID creates a management-group-scoped set. Immutable. |
| `parameters` | `string` | `null` | JSON parameter definitions. Reducing the parameter count forces replacement. |
| `metadata` | `string` | `null` | JSON metadata. |
| `definition_groups` | `map(object)` | `{}` | Initiative groups: `name`, optional `display_name`, `category`, `description`, `additional_metadata_resource_id`. |
| `definition_references` | `map(object)` | — | At least one entry. Each has `policy_definition_id` (existing definition) or `policy_definition_key` (a definition of this call) — exactly one; optional `reference_id` (unique within the set), `parameter_values` (JSON), `policy_group_names` (set of `definition_groups` names), `version` (`{major}.{minor}[.*][-preview]`, e.g. `1.0` or `1.0.*`). |

### `policy_assignments` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | 1–24 characters at management group scope, 1–64 elsewhere; none of `# < > % & : \ ? /`; not whitespace-only; no trailing period or space. Immutable. |
| `scope_type` | `string` | — | `management_group`, `subscription` or `resource_group`. Selects the resource type; never inferred from the ID. |
| `scope_id` | `string` | — | Full ARM scope ID matching `scope_type`: management group ID, `/subscriptions/<guid>`, or `/subscriptions/<guid>/resourceGroups/<name>`. |
| `policy_definition_id` | `string` | `null` | Existing definition or set definition ARM ID (built-in IDs without a scope are accepted). Exactly one of this, `policy_definition_key`, `policy_set_definition_key`. Immutable. |
| `policy_definition_key` | `string` | `null` | Key of a definition in `policy_definitions`. Exactly one of the three reference forms. |
| `policy_set_definition_key` | `string` | `null` | Key of a set in `policy_set_definitions`. Exactly one of the three reference forms. |
| `display_name` | `string` | `null` | 1–128 characters when set. |
| `description` | `string` | `null` | Free text. |
| `enforce` | `bool` | `true` | Enforcement mode. `false` reports compliance without denying/modifying. |
| `location` | `string` | `null` | Required when `identity` is set (the provider's rule). |
| `parameters` | `string` | `null` | JSON parameter values. |
| `metadata` | `string` | `null` | JSON metadata. |
| `not_scopes` | `list(string)` | `[]` | Scopes excluded from the assignment. |
| `identity` | `object` | `null` | `type` (`SystemAssigned` or `UserAssigned`) plus `identity_ids` (user-assigned IDs; required for `UserAssigned`, forbidden for `SystemAssigned`). |
| `non_compliance_messages` | `list(object)` | `[]` | `content` plus optional `policy_definition_reference_id`; both non-empty when set. |
| `overrides` | `list(object)` | `[]` | `value` plus optional `selectors` (`kind` `resourceLocation`/`policyDefinitionReferenceId`, `in`/`not_in` lists — one of the two per selector). |
| `resource_selectors` | `list(object)` | `[]` | `name` plus required `selectors` (`kind` `resourceLocation`/`resourceType`/`resourceWithoutLocation`, `in`/`not_in` up to 50 values each, one of the two per selector). |

### `policy_exemptions` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | 1–64 characters, same character rules as assignments; immutable. |
| `scope_type` | `string` | — | `management_group`, `subscription` or `resource_group`. |
| `scope_id` | `string` | — | Full ARM scope ID matching `scope_type`. Must be at or below the assignment's scope (API-side check). |
| `exemption_category` | `string` | — | `Waiver` or `Mitigated` (case-sensitive). |
| `policy_assignment_id` | `string` | `null` | Existing policy assignment ARM ID. Exactly one of this and `policy_assignment_key`. Immutable. |
| `policy_assignment_key` | `string` | `null` | Key of an assignment in `policy_assignments`. Exactly one of the two. |
| `display_name` | `string` | `null` | 1–128 characters when set. |
| `description` | `string` | `null` | 1–512 characters when set. |
| `expires_on` | `string` | `null` | ISO 8601 date or date-time in UTC, e.g. `2027-01-01` or `2027-01-01T00:00:00Z`. |
| `policy_definition_reference_ids` | `list(string)` | `[]` | Reference IDs of the initiative definitions the exemption applies to. |
| `metadata` | `string` | `null` | JSON metadata. |

## Outputs

| Name | Description |
|---|---|
| `policy_definition_ids` | Map of key => definition resource ID. |
| `policy_definition_role_definition_ids` | Map of key => list of role definition IDs extracted from the definition's `policy_rule` (roles a DeployIfNotExists/Modify identity needs). |
| `policy_set_definition_ids` | Map of key => initiative resource ID (subscription or management group scoped). |
| `policy_assignment_ids` | Map of key => assignment resource ID. |
| `policy_assignment_principal_ids` | Map of key => assignment identity principal ID, for entries with an identity — grant this principal the roles it needs. |
| `policy_exemption_ids` | Map of key => exemption resource ID. |

## Example

```hcl
policy_definitions = {
  "deny-public-ip" = {
    name         = "example-deny-public-ip"
    display_name = "Deny public IP addresses"
    mode         = "All"
    policy_rule = jsonencode({
      "if" = {
        field  = "type"
        equals = "Microsoft.Network/publicIPAddresses"
      }
      "then" = { effect = "Deny" }
    })
  }
}

policy_set_definitions = {
  "baseline" = {
    name         = "example-baseline"
    display_name = "Example baseline"
    definition_groups = {
      "network" = { name = "network", display_name = "Network controls" }
    }
    definition_references = {
      "deny-public-ip" = {
        policy_definition_key = "deny-public-ip"
        reference_id          = "deny-public-ip-reference"
        policy_group_names    = ["network"]
      }
    }
  }
}

policy_assignments = {
  "platform-baseline" = {
    name                      = "example-platform-base"
    scope_type                = "management_group"
    scope_id                  = "/providers/Microsoft.Management/managementGroups/example-platform"
    policy_set_definition_key = "baseline"
    enforce                   = true
  }
}

policy_exemptions = {
  "legacy-network" = {
    name                  = "example-legacy-network"
    scope_type            = "subscription"
    scope_id              = "/subscriptions/00000000-0000-0000-0000-000000000000"
    exemption_category    = "Waiver"
    policy_assignment_key = "platform-baseline"
    expires_on            = "2027-01-01T00:00:00Z"
  }
}
```

## Notes

- Keys are arbitrary unique identifiers, not policy names. Outputs are keyed by
  the same keys; references inside the call use keys, everything else uses full
  ARM IDs. Wire `azure/management-group` outputs into `scope_id` /
  `management_group_id`; `azure/subscription` GUIDs become
  `"/subscriptions/<guid>"`.
- **Provider subscription caveat.** With `management_group_id = null`, a
  definition or initiative is created in the subscription the provider is
  configured against, not "globally". Assignments in other subscriptions cannot
  reference it. Set `management_group_id` for definitions and initiatives that
  cross subscription boundaries.
- **Assignments dispatch on `scope_type`, not on the ID** (`for_each` filters
  cannot depend on an unknown value). A `scope_id` produced by another module
  is fine; its format validation is deferred until the value is known. Use the
  canonical casing ARM emits (`/subscriptions/...`, `/resourceGroups/...`): the
  module's shape check is case-insensitive, but the provider's subscription and
  resource-group ID validators are not, so a lowercased `subscriptions` segment
  fails at plan.
- **Initiative reference order.** `definition_references` and `definition_groups`
  are maps; the provider's reference list is built in lexical key order. Renaming
  or reordering keys reorders the list in place — cosmetically noisy but not
  destructive.
- **Blast radius.** `enforce = true` is the provider default and mirrored here.
  A Deny effect rejects matching requests at and below the assignment scope;
  Modify/DeployIfNotExists change them; `not_scopes` carves out exclusions.
  Changing an assignment's definition is immutable-by-ID in practice.
- **Identities and remediation.** A DeployIfNotExists or Modify assignment needs
  `location` and an identity, and that identity needs the roles listed in
  `policy_definition_role_definition_ids`. This module exports
  `policy_assignment_principal_ids` but does not create role assignments —
  subscription-scope grants go through `azure/subscription-iam`; management
  group scope has no assignment module yet. Remediation tasks themselves are
  out of scope.
- **Replacement.** `name`, `policy_type` and `management_group_id` force
  replacement of definitions and initiatives; reducing the number of set
  definition `parameters` also forces replacement. Replacing a definition or
  initiative that existing assignments reference breaks those assignments until
  they are re-pointed.
- **Exemption scope** must be at or below the exempted assignment's scope; this
  is checked by the API, not by the provider or module.
- **Eventual consistency.** The provider polls assignments for up to 30 minutes
  after create/update; downstream exemptions can lag. Destroys of referenced
  assignments can fail while exemptions remain.
- Built-in definitions and initiatives are referenced by ID (the
  `azurerm_policy_definition_built_in` / `azurerm_policy_set_definition_built_in`
  data sources produce them); `policy_type` is fixed to `Custom` for the
  objects this module creates.

## Import

Definitions import by resource ID (subscription or management group form):

```shell
tofu import 'azurerm_policy_definition.definition["deny-public-ip"]' "/providers/Microsoft.Management/managementGroups/example-platform/providers/Microsoft.Authorization/policyDefinitions/example-deny-public-ip"
```

Initiatives import the same way, against the resource that owns the scope:

```shell
tofu import 'azurerm_policy_set_definition.set_definition["baseline"]' "/subscriptions/00000000-0000-0000-0000-000000000000/providers/Microsoft.Authorization/policySetDefinitions/example-baseline"
tofu import 'azurerm_management_group_policy_set_definition.set_definition["baseline-mg"]' "/providers/Microsoft.Management/managementGroups/example-platform/providers/Microsoft.Authorization/policySetDefinitions/example-baseline-mg"
```

Assignments and exemptions import by their scoped resource ID; the address uses
the resource that matches `scope_type`:

```shell
tofu import 'azurerm_management_group_policy_assignment.mg_assignment["platform-baseline"]' "/providers/Microsoft.Management/managementGroups/example-platform/providers/Microsoft.Authorization/policyAssignments/example-platform-base"
tofu import 'azurerm_subscription_policy_assignment.sub_assignment["sub-baseline"]' "/subscriptions/00000000-0000-0000-0000-000000000000/providers/Microsoft.Authorization/policyAssignments/example-sub-baseline"
tofu import 'azurerm_resource_group_policy_assignment.rg_assignment["rg-baseline"]' "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/example-rg/providers/Microsoft.Authorization/policyAssignments/example-rg-baseline"
tofu import 'azurerm_subscription_policy_exemption.sub_exemption["legacy-network"]' "/subscriptions/00000000-0000-0000-0000-000000000000/providers/Microsoft.Authorization/policyExemptions/example-legacy-network"
```
