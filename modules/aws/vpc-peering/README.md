# aws/vpc-peering

Map-keyed module for AWS VPC peering connections
(`aws_vpc_peering_connection`), cross-account/cross-region accepters
(`aws_vpc_peering_connection_accepter`), and standalone DNS resolution
options (`aws_vpc_peering_connection_options`).

Each consumer unit configures a single AWS provider (one account and
region), so the three resources are exposed as independent optional maps:

- **Same-account, same-region**: create a `connections` entry with
  `auto_accept = true` and optional inline `requester` / `accepter` DNS
  resolution blocks.
- **Cross-region or cross-account**:
  1. Requester unit: create a `connections` entry (`auto_accept = false`,
     `peer_region` and/or `peer_owner_id`, no inline DNS options).
  2. Accepter unit: create an `accepters` entry (`vpc_peering_connection_id`,
     `auto_accept = true`, optional `accepter` DNS options and local tags).
  3. Requester DNS options (once active): create an `options` entry in a
     downstream requester unit (via `vpc_peering_connection_id`) or add
     an `options` entry in a second pass after acceptance.

## Destroy semantics (read before using)

- Removing a `connections` key **deletes** the VPC peering connection in
  AWS; any VPC routes pointing at it become `blackhole` until removed.
- Removing an `accepters` key removes `aws_vpc_peering_connection_accepter`
  from Terraform state **only** — it does not delete or reject the
  peering connection in AWS.
- Removing an `options` key is a **no-op in AWS** — it removes
  `aws_vpc_peering_connection_options` from state only and leaves the
  peering connection's DNS resolution flags as-is.
- Changing `vpc_id`, `peer_vpc_id`, `peer_owner_id`, or `peer_region` on
  `connections` (or `vpc_peering_connection_id` on `accepters`/`options`)
  forces replacement; DNS options and tags update in place.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `connections` | `map(object)` | `{}` | Map of requester-side VPC peering connections keyed by an arbitrary unique identifier. |
| `accepters` | `map(object)` | `{}` | Map of accepter-side VPC peering connection accepters keyed by an arbitrary unique identifier. |
| `options` | `map(object)` | `{}` | Map of standalone VPC peering connection DNS options keyed by an arbitrary unique identifier. |

### `connections` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Name tag applied to the requester-side peering connection; non-empty and at most 255 characters (validated client-side). |
| `vpc_id` | `string` | — | Requester VPC ID (typically from `aws/vpc` outputs). Changing forces replacement. |
| `peer_vpc_id` | `string` | — | Accepter (peer) VPC ID; must differ from `vpc_id` (validated). Changing forces replacement. |
| `peer_owner_id` | `string` | — | 12-digit AWS account ID of the peer VPC owner (validated). Omit for same-account peering. Changing forces replacement. |
| `peer_region` | `string` | — | AWS region of the peer VPC for inter-region peering. Cannot be set when `auto_accept = true` (validated). Changing forces replacement. |
| `auto_accept` | `bool` | `false` | Automatically accept the peering connection. Succeeds only when both VPCs are in the same account and region (`peer_region` must be unset; `peer_owner_id` must be omitted or equal to the provider's account ID). |
| `requester` | `object` | — | `{allow_remote_vpc_dns_resolution}` — requester-side DNS option. Requires `auto_accept = true` (validated); do not combine with standalone `options`. |
| `accepter` | `object` | — | `{allow_remote_vpc_dns_resolution}` — accepter-side DNS option. Requires `auto_accept = true` (validated); do not combine with standalone `options`. |
| `tags` | `map(string)` | `{}` | Tags on the requester side; merged with `Name = name` (`Name` wins on collision). |

### `accepters` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `vpc_peering_connection_id` | `string` | — | Peering connection ID (`pcx-...`) created by the requester. Unique across entries (validated). Changing forces replacement. |
| `auto_accept` | `bool` | `true` | Accept the peering connection request. Set `false` only to adopt an existing connection without accepting it. |
| `name` | `string` | — | Optional Name tag applied on the accepter side (peering tags are not shared across accounts or regions); non-empty and at most 255 characters (validated). |
| `accepter` | `object` | — | `{allow_remote_vpc_dns_resolution}` — accepter-side DNS option. Do not combine with standalone `options`. |
| `requester` | `object` | — | `{allow_remote_vpc_dns_resolution}` — requester-side DNS option (only valid for same-account, same-region peerings; AWS rejects modifying requester options from a different account/region). |
| `tags` | `map(string)` | `{}` | Tags on the accepter side; merged with `Name = name` when `name` is set (`Name` wins on collision; consumer tags win on any other key). |

### `options` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `connection_key` | `string` | — | Key of an in-module entry in `connections` (must not also set inline `requester`/`accepter`). Exactly one of `connection_key`, `accepter_key`, or `vpc_peering_connection_id` (validated). |
| `accepter_key` | `string` | — | Key of an in-module entry in `accepters` (must not also set inline `requester`/`accepter`). Exactly one of `connection_key`, `accepter_key`, or `vpc_peering_connection_id` (validated). |
| `vpc_peering_connection_id` | `string` | — | Existing active peering connection ID (`pcx-...`). Exactly one of `connection_key`, `accepter_key`, or `vpc_peering_connection_id` (validated). |
| `requester` | `object` | — | `{allow_remote_vpc_dns_resolution}` — requester-side DNS option. Set at least one of `requester` or `accepter` (validated). |
| `accepter` | `object` | — | `{allow_remote_vpc_dns_resolution}` — accepter-side DNS option. Set at least one of `requester` or `accepter` (validated). |

## Outputs

`connection_ids` — map of connection key => VPC peering connection ID (`pcx-...`).
`connection_accept_statuses` — map of connection key => peering accept status (`active`, `pending-acceptance`, ...).
`accepter_ids` — map of accepter key => VPC peering connection ID (`pcx-...`).
`accepter_accept_statuses` — map of accepter key => peering accept status.
`accepter_vpc_ids` — map of accepter key => accepter-side local VPC ID.
`accepter_peer_vpc_ids` — map of accepter key => requester-side VPC ID.
`accepter_peer_owner_ids` — map of accepter key => AWS account ID of the requester VPC.
`accepter_peer_regions` — map of accepter key => AWS region of the accepter VPC (note: upstream `aws_vpc_peering_connection_accepter.peer_region` reports the accepter region, not the requester's).
`options_ids` — map of options key => VPC peering connection options ID (`pcx-...`).

## Examples

### Same-account, same-region

```hcl
connections = {
  "app-to-shared" = {
    name        = "example-app-to-shared"
    vpc_id      = dependency.vpc.outputs.vpc_ids["app"]
    peer_vpc_id = dependency.vpc.outputs.vpc_ids["shared"]
    auto_accept = true
    requester = {
      allow_remote_vpc_dns_resolution = true
    }
    accepter = {
      allow_remote_vpc_dns_resolution = true
    }
  }
}
```

### Cross-account or cross-region

```hcl
# 1. Requester unit (e.g. us-east-1, account 111111111111)
connections = {
  "to-dr" = {
    name          = "example-to-dr"
    vpc_id        = dependency.vpc.outputs.vpc_ids["primary"]
    peer_vpc_id   = "vpc-0987654321fedcba0"
    peer_owner_id = "222222222222"
    peer_region   = "eu-central-1"
  }
}

# 2. Accepter unit (eu-central-1, account 222222222222)
accepters = {
  "from-primary" = {
    name                      = "example-from-primary"
    vpc_peering_connection_id = dependency.peering_requester.outputs.connection_ids["to-dr"]
    auto_accept               = true
    accepter = {
      allow_remote_vpc_dns_resolution = true
    }
  }
}

# 3. Requester options unit (us-east-1, account 111111111111; depends on accepter)
options = {
  "to-dr" = {
    vpc_peering_connection_id = dependency.peering_accepter.outputs.accepter_ids["from-primary"]
    requester = {
      allow_remote_vpc_dns_resolution = true
    }
  }
}
```

## Notes

- **Two-step lifecycle for cross-account / cross-region `options`**: AWS
  rejects `ModifyVpcPeeringConnectionOptions` while a peering is
  `pending-acceptance`. When `auto_accept = false`, do not attach an
  `options` entry via `connection_key` in the initial creation pass —
  place `options` in a downstream unit referencing
  `vpc_peering_connection_id` after the accepter unit runs, or add the
  `options` entry on a second apply once the peering is `active`.
- **Do not mix inline and standalone options**: never manage the same
  peering connection with both inline `requester`/`accepter` blocks on
  `connections`/`accepters` and a standalone `options` entry (blocked by
  precondition for in-module keys; avoid for external IDs too).
- **Cross-VPC DNS resolution**: both VPCs must also have
  `enable_dns_support = true` and `enable_dns_hostnames = true` (in
  `aws/vpc`) for private DNS resolution across the peering to work.
- **EC2-Classic attributes removed**: `allow_classic_link_to_remote_vpc`
  and `allow_vpc_to_remote_classic_link` were removed in AWS provider
  v5.0 and are intentionally omitted.
- **Routing is separate**: peering alone does not route traffic; pair
  with `aws/route-table` (`vpc_peering_connection_id` target) on route
  tables in both VPCs.
- **Tags are account/region local**: AWS does not replicate peering tags
  between requester and accepter; set `name`/`tags` independently on
  `accepters`.
- **Import `auto_accept` drift**: AWS `DescribeVpcPeeringConnections`
  does not return `auto_accept`, so after importing
  `aws_vpc_peering_connection` or `aws_vpc_peering_connection_accepter`,
  the next plan may show an in-place update for `auto_accept`.

## Import

`aws_vpc_peering_connection` — VPC peering connection ID only: `pcx-xxxxx`.
`aws_vpc_peering_connection_accepter` — VPC peering connection ID only: `pcx-xxxxx`.
`aws_vpc_peering_connection_options` — VPC peering connection ID only: `pcx-xxxxx`.
