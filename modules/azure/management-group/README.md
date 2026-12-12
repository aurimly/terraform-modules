# azure/management-group

Map-keyed module for Azure management group hierarchies and management group
subscription associations. Each `management_groups` entry creates one
`azurerm_management_group`; entries reference their parent by key, so one call
builds a whole tree in create order. Each `subscription_associations` entry
creates one `azurerm_management_group_subscription_association`, moving a
subscription under a management group.

Nesting is level-split: the module declares six `azurerm_management_group`
resource blocks, one per depth, and each level references only the level above
it. That keeps the graph acyclic while still creating the tree in one call,
at the cost of a hard six-level cap — Azure's own limit for management group
depth (not counting the tenant root or subscriptions).

Requires azurerm >= 5.0.0 (schema verified against 5.16.0).

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `management_groups` | `map(object)` | `{}` | Map of management groups keyed by an arbitrary unique ID. |
| `subscription_associations` | `map(object)` | `{}` | Map of subscription associations keyed by an arbitrary unique ID. |

### `management_groups` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | `null` | Management group name, unique within the tenant; 1–90 characters from ASCII letters, digits, `-`, `_`, `(`, `)`, `.`. Forces replacement when changed. When omitted Azure generates a UUID, which is stable but opaque — set it for anything long-lived. The module rejects duplicates (case-insensitive) and invalid characters at plan time. |
| `display_name` | `string` | `null` | Friendly name shown in the portal. Defaults to `name` when omitted; empty or whitespace values are rejected (the provider would silently fall back to `name`). |
| `parent_management_group_key` | `string` | `null` | Key of another entry of the same map to nest this group under. Mutually exclusive with `parent_management_group_id`; must reference an existing key and cannot be the entry's own key. A parent chain with a cycle or more than six levels fails the plan. |
| `parent_management_group_id` | `string` | `null` | ID of an existing management group managed outside this call, `/providers/Microsoft.Management/managementGroups/<name>` (exact casing). Mutually exclusive with `parent_management_group_key`. |

### `subscription_associations` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `subscription_id` | `string` | — | Bare subscription GUID (8-4-4-4-12 hex, any casing) to move under the group. A full `/subscriptions/<guid>` ID is rejected. Must be unique across entries — a subscription has one parent. |
| `management_group_key` | `string` | `null` | Key of a group in `management_groups`. Exactly one of `management_group_key` and `management_group_id` per entry. |
| `management_group_id` | `string` | `null` | ID of an existing management group, `/providers/Microsoft.Management/managementGroups/<name>`. Exactly one of the two parent fields per entry. |

## Outputs

| Name | Description |
|---|---|
| `management_group_ids` | Map of key => group resource ID (`/providers/Microsoft.Management/managementGroups/<name>`). Feed this to `azure/policy` for `scope_id` and `management_group_id`, or to `azure/subscription-iam`-style role assignments at management group scope. The output carries the cycle/depth precondition. |
| `management_group_names` | Map of key => group name. Resolves the UUIDs Azure generates for entries without `name`. |
| `tenant_scoped_ids` | Map of key => tenant-scoped group ID (`/tenants/<tenant-id>/providers/Microsoft.Management/managementGroups/<name>`). |
| `subscription_association_ids` | Map of key => association resource ID (`/providers/Microsoft.Management/managementGroups/<mg>/subscriptions/<guid>`). |

## Example

```hcl
management_groups = {
  "platform" = {
    name         = "example-platform"
    display_name = "Example Platform"
  }
  "platform-prod" = {
    name                        = "example-platform-prod"
    display_name                = "Example Platform Production"
    parent_management_group_key = "platform"
  }
  "external-child" = {
    name                       = "example-external-child"
    parent_management_group_id = "/providers/Microsoft.Management/managementGroups/example-external"
  }
}

subscription_associations = {
  "platform-prod-sub" = {
    subscription_id      = "12345678-1234-5678-9012-123456789012"
    management_group_key = "platform-prod"
  }
  "external-sub" = {
    subscription_id     = "00000000-0000-0000-0000-000000000000"
    management_group_id = "/providers/Microsoft.Management/managementGroups/example-external"
  }
}
```

## Notes

- Keys are arbitrary unique identifiers, not management group names — several
  entries can share a `display_name`, and names may be tenant-generated UUIDs.
  The key is what outputs are keyed by and what `moved` blocks address.
- **Wiring.** Hand `management_group_ids` to `azure/policy` (`scope_id`,
  `management_group_id`) and to role assignments at management group scope.
  `azure/subscription` outputs bare subscription GUIDs; pass those straight
  into `subscription_associations.subscription_id`. Scope IDs are full ARM
  IDs everywhere else, never keys — keys only exist inside this module.
- **Six-level cap.** Azure allows up to six levels of management groups below
  the tenant root (and 10,000 groups per directory, one parent per group or
  subscription). The module instantiates `level_1`..`level_6` by depth within
  the call; a chain of seven or a parent cycle fails the plan before any
  resource is created. Groups parented by `parent_management_group_id` count
  as depth 1 here regardless of their real depth outside the call — the cap
  applies to the key-linked chains this module creates.
- **Re-parenting.** Moving a group to a *different depth* changes its resource
  address (`azurerm_management_group.level_<depth>["<key>"]`), so the plan
  destroys and recreates it; Azure refuses to delete a group that still has
  children or subscriptions. Before applying such a move, add a `moved` block
  (or run `tofu state mv`) for the group **and every descendant** — each one
  changes level. Same-depth re-parenting is an in-place update in the provider
  and needs no `moved` block.

  ```hcl
  moved {
    from = azurerm_management_group.level_2["platform"]
    to   = azurerm_management_group.level_3["platform"]
  }
  ```

- **Raw parent IDs.** Use `parent_management_group_id` only for groups managed
  outside this call. A raw ID pointing at another group in the same call
  creates no dependency edge, so create order is unguaranteed and ARM may
  reject the child because its parent does not exist yet; use
  `parent_management_group_key` for in-call parents.
- **Names are immutable.** Changing `name` replaces the management group (and
  breaks every scope ID that referenced it). Azure allows only letters,
  digits, `-`, `_`, `(`, `)`, `.`; the provider validates this too, and the
  module mirrors it.
- **Do not also set `subscription_ids`.** The module never sets it on
  `azurerm_management_group`; the provider documents `subscription_ids` and
  `azurerm_management_group_subscription_association` as unsupported together
  ("results will be unpredictable"). Manage memberships in one place.
- **Association semantics.** Attaching a subscription to a management group
  moves it (a subscription has exactly one parent), and creating an
  association that already exists fails with the provider's import-exists
  error — import it instead. Destroying the association removes the
  subscription from the group and Azure re-parents it to the tenant root
  group; the subscription itself is never deleted. Deleting a management
  group requires it to be empty of children and subscriptions.
- **Permissions.** Callers need management group write access on the tenant
  root (or the target parent). The first management group in a tenant usually
  requires the Global Administrator "elevate access" step once — done in the
  portal, not by this module — after which normal RBAC suffices. The azurerm
  provider still requires a `subscription_id` in its provider block even
  though these resources are tenant-scoped.
- The provider does not treat management group tags as a first-class
  attribute; this module exposes none.

## Import

Management groups import by resource ID, addressed at their depth within the
call (depth = 1 + number of ancestors managed in the same call):

```shell
tofu import 'azurerm_management_group.level_1["platform"]' /providers/Microsoft.Management/managementGroups/example-platform
tofu import 'azurerm_management_group.level_2["platform-prod"]' /providers/Microsoft.Management/managementGroups/example-platform-prod
```

Subscription associations import by association ID:

```shell
tofu import 'azurerm_management_group_subscription_association.association["platform-prod-sub"]' /providers/Microsoft.Management/managementGroups/example-platform-prod/subscriptions/12345678-1234-5678-9012-123456789012
```
