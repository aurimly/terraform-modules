# aws/route-table

Map-keyed module for AWS VPC routing: route tables (`aws_route_table`),
standalone routes (`aws_route`), subnet and gateway associations
(`aws_route_table_association`), main route table associations
(`aws_main_route_table_association`), and Virtual Private Gateway route
propagations (`aws_vpn_gateway_route_propagation`).

Routes and VGW propagations are always managed as standalone resources
— never inline on `aws_route_table` — so Gateway VPC Endpoints
(`aws/vpc-endpoints`) and downstream route units (e.g. peering routes
added later) coexist without overwriting each other. Every sub-resource
targets either an in-module route table via `route_table_key` or an
external route table via `route_table_id`.

## Destroy semantics (read before using)

- Removing a `route_tables` key destroys the route table; AWS rejects
  deletion while any subnet or gateway association (or main route table
  status) still points at it.
- Removing an `associations` key disassociates the subnet or gateway; a
  disassociated subnet falls back to the VPC's main route table.
- Removing a `main_route_table_associations` key reverts the VPC's main
  route table back to `original_route_table_id` (the VPC's original
  default route table, which must still exist in AWS).
- Changing `vpc_id` on a route table or changing `route_table_id` /
  destination on a route forces replacement; changing a route's target
  updates in place.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `route_tables` | `map(object)` | `{}` | Map of route tables keyed by an arbitrary unique identifier. |
| `routes` | `map(object)` | `{}` | Map of standalone routes keyed by an arbitrary unique identifier. |
| `associations` | `map(object)` | `{}` | Map of subnet or gateway route table associations keyed by an arbitrary unique identifier. |
| `main_route_table_associations` | `map(object)` | `{}` | Map of VPC main route table promotions keyed by an arbitrary unique identifier. |
| `vpn_gateway_route_propagations` | `map(object)` | `{}` | Map of VGW route propagations keyed by an arbitrary unique identifier. |

### `route_tables` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Name tag applied to the route table; non-empty and at most 255 characters (validated client-side). |
| `vpc_id` | `string` | — | VPC ID for the route table (typically from `aws/vpc` outputs). Changing forces replacement. |
| `tags` | `map(string)` | `{}` | Tags; merged with `Name = name` (`Name` wins on collision; consumer tags win on any other key). |

### `routes` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `route_table_key` | `string` | — | Key of an in-module entry in `route_tables`. Set exactly one of `route_table_key` or `route_table_id` (validated). |
| `route_table_id` | `string` | — | ID of an existing external route table (e.g. `vpc_main_route_table_ids`). Set exactly one of `route_table_key` or `route_table_id` (validated). |
| `destination_cidr_block` | `string` | — | IPv4 destination CIDR with host bits unset (e.g. `0.0.0.0/0`, `10.1.0.0/16`). Set exactly one destination (validated). |
| `destination_ipv6_cidr_block` | `string` | — | IPv6 destination CIDR (e.g. `::/0`, `2001:db8::/32`). Set exactly one destination (validated). |
| `destination_prefix_list_id` | `string` | — | Managed prefix list ID (`pl-...`). Set exactly one destination (validated). |
| `carrier_gateway_id` | `string` | — | Wavelength Carrier Gateway target (`cagw-...`). Set exactly one target (validated). |
| `core_network_arn` | `string` | — | AWS Cloud WAN core network ARN target. Set exactly one target (validated). |
| `egress_only_gateway_id` | `string` | — | IPv6 Egress-Only Internet Gateway target (`eigw-...`; from `aws/internet-gateway`). Cannot pair with IPv4 `destination_cidr_block` (validated). |
| `gateway_id` | `string` | — | Internet Gateway (`igw-...`), Virtual Private Gateway (`vgw-...`), or `"local"` target. Set exactly one target (validated). |
| `local_gateway_id` | `string` | — | Outposts Local Gateway target (`lgw-...`). Set exactly one target (validated). |
| `nat_gateway_id` | `string` | — | NAT Gateway target (`nat-...`; from `aws/nat`). Set exactly one target (validated). |
| `network_interface_id` | `string` | — | Elastic Network Interface target (`eni-...`). Set exactly one target (validated). |
| `transit_gateway_id` | `string` | — | Transit Gateway target (`tgw-...`; from `aws/transit-gateway`). Set exactly one target (validated). |
| `vpc_endpoint_id` | `string` | — | VPC Endpoint target (`vpce-...`, e.g. Gateway Load Balancer endpoint). Set exactly one target (validated). |
| `vpc_peering_connection_id` | `string` | — | VPC Peering Connection target (`pcx-...`; from `aws/vpc-peering`). Set exactly one target (validated). |

### `associations` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `route_table_key` | `string` | — | Key of an in-module entry in `route_tables`. Exactly one of `route_table_key` or `route_table_id` (validated). |
| `route_table_id` | `string` | — | Existing external route table ID. Exactly one of `route_table_key` or `route_table_id` (validated). |
| `subnet_id` | `string` | — | Subnet ID (`subnet-...`) to associate. Exactly one of `subnet_id` or `gateway_id` (validated); unique across entries. |
| `gateway_id` | `string` | — | Internet Gateway or Virtual Private Gateway ID for an edge association. Exactly one of `subnet_id` or `gateway_id` (validated); unique across entries. |

### `main_route_table_associations` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `vpc_id` | `string` | — | VPC ID whose main route table is being set. Unique across entries (validated). |
| `route_table_key` | `string` | — | Key of an in-module entry in `route_tables`. Exactly one of `route_table_key` or `route_table_id` (validated). |
| `route_table_id` | `string` | — | Existing external route table ID. Exactly one of `route_table_key` or `route_table_id` (validated). |

### `vpn_gateway_route_propagations` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `route_table_key` | `string` | — | Key of an in-module entry in `route_tables`. Exactly one of `route_table_key` or `route_table_id` (validated). |
| `route_table_id` | `string` | — | Existing external route table ID. Exactly one of `route_table_key` or `route_table_id` (validated). |
| `vpn_gateway_id` | `string` | — | Virtual Private Gateway ID (`vgw-...`; from `aws/site-to-site-vpn`). Unique per route table (validated). |

## Outputs

`route_table_ids` — map of route table key => route table ID (`rtb-...`).
`route_table_arns` — map of route table key => route table ARN.
`route_table_owner_ids` — map of route table key => AWS account ID that owns the route table.
`route_ids` — map of route key => route identifier (`r-rtb-...`).
`association_ids` — map of association key => route table association ID (`rtbassoc-...`).
`main_route_table_association_ids` — map of main association key => main route table association ID (`rtbassoc-...`).
`main_route_table_original_ids` — map of main association key => original VPC main route table ID restored on destroy.
`vpn_gateway_route_propagation_ids` — map of propagation key => VGW route propagation resource ID.

## Example

```hcl
route_tables = {
  "public" = {
    name   = "example-rt-public"
    vpc_id = dependency.vpc.outputs.vpc_ids["main"]
  }
  "private-a" = {
    name   = "example-rt-private-a"
    vpc_id = dependency.vpc.outputs.vpc_ids["main"]
  }
  "private-b" = {
    name   = "example-rt-private-b"
    vpc_id = dependency.vpc.outputs.vpc_ids["main"]
  }
}

routes = {
  "public-ipv4" = {
    route_table_key        = "public"
    destination_cidr_block = "0.0.0.0/0"
    gateway_id             = dependency.igw.outputs.internet_gateway_ids["main"]
  }
  "public-ipv6" = {
    route_table_key             = "public"
    destination_ipv6_cidr_block = "::/0"
    gateway_id                  = dependency.igw.outputs.internet_gateway_ids["main"]
  }
  "private-a-nat" = {
    route_table_key        = "private-a"
    destination_cidr_block = "0.0.0.0/0"
    nat_gateway_id         = dependency.nat.outputs.nat_gateway_ids["az-a"]
  }
  "private-a-ipv6" = {
    route_table_key             = "private-a"
    destination_ipv6_cidr_block = "::/0"
    egress_only_gateway_id      = dependency.igw.outputs.egress_only_internet_gateway_ids["main"]
  }
  "private-b-nat" = {
    route_table_key        = "private-b"
    destination_cidr_block = "0.0.0.0/0"
    nat_gateway_id         = dependency.nat.outputs.nat_gateway_ids["az-b"]
  }
}

associations = {
  "public-a" = {
    route_table_key = "public"
    subnet_id       = dependency.subnets.outputs.subnet_ids["public-a"]
  }
  "public-b" = {
    route_table_key = "public"
    subnet_id       = dependency.subnets.outputs.subnet_ids["public-b"]
  }
  "private-a" = {
    route_table_key = "private-a"
    subnet_id       = dependency.subnets.outputs.subnet_ids["private-a"]
  }
  "private-b" = {
    route_table_key = "private-b"
    subnet_id       = dependency.subnets.outputs.subnet_ids["private-b"]
  }
}
```

## Notes

- Do not mix standalone `aws_route` or `aws_vpn_gateway_route_propagation`
  resources with an externally managed `aws_route_table` that defines
  inline `route` blocks or `propagating_vgws` — AWS/Terraform will
  repeatedly overwrite each other.
- Do not combine `main_route_table_associations` with
  `aws_default_route_table` on the same VPC. Because destroying
  `aws_main_route_table_association` restores the original main route
  table (`original_route_table_id`), do not delete the VPC's default
  route table out-of-band.
- AWS creates each VPC's CIDR `local` route implicitly; it cannot be
  created fresh via `aws_route` (only imported or modified for custom
  local/edge routing — `gateway_id = "local"` is intentionally allowed).
- Edge associations (`associations.*.gateway_id`) attach a route table
  to an Internet Gateway or Virtual Private Gateway for ingress routing
  and support a restricted set of AWS route targets (e.g. `local`,
  `network_interface_id`, `vpc_endpoint_id`).
- `aws_route.instance_id` was deprecated/removed in favor of
  `network_interface_id` and is intentionally omitted.
- NAT64 routes (`destination_ipv6_cidr_block = "64:ff9b::/96"` with
  `nat_gateway_id`) are supported; `egress_only_gateway_id` is
  IPv6-only and rejects IPv4 `destination_cidr_block` client-side.
- Gateway VPC Endpoints (`aws/vpc-endpoints`) inject routes into route
  tables via `route_table_ids`; because this module never uses inline
  `route` blocks, both modules work together cleanly.

## Import

`aws_route_table` — route table ID only: `rtb-xxxxx`.
`aws_route` — `<route-table-id>_<destination>`:
- IPv4: `rtb-xxxxx_0.0.0.0/0`
- IPv6: `rtb-xxxxx_::/0`
- Prefix list: `rtb-xxxxx_pl-xxxxx`

`aws_route_table_association` — `<subnet-id>/<route-table-id>` or `<gateway-id>/<route-table-id>`.
`aws_main_route_table_association` — not importable upstream; apply adopts/replaces the VPC's main route table association.
`aws_vpn_gateway_route_propagation` — not importable upstream; apply reconciles propagation state.
