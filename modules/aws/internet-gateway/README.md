# aws/internet-gateway

Map-keyed module for AWS Internet Gateways (`aws_internet_gateway`) and
IPv6 Egress-Only Internet Gateways (`aws_egress_only_internet_gateway`).

## Destroy semantics (read before using)

- Removing an `internet_gateways` key detaches and destroys the Internet
  Gateway. AWS rejects detachment/deletion while any ENI in the VPC
  still holds a public IPv4 address, Elastic IP, or public NAT gateway —
  destroy dependent public resources (e.g. `aws/nat`, public load
  balancers) first.
- Changing `vpc_id` on `aws_internet_gateway` updates in place
  (detaches from the old VPC and attaches to the new one, subject to the
  same dependency check). Because `vpc_id` is optional and computed
  upstream, unsetting `vpc_id` (`null`) after previously setting it does
  not detach the gateway (state retains the existing attachment).
- Changing `vpc_id` on `aws_egress_only_internet_gateway` forces
  replacement.
- Removing an `egress_only_internet_gateways` key destroys the EIGW; any
  IPv6 routes still pointing at it become `blackhole` until updated or
  removed.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `internet_gateways` | `map(object)` | `{}` | Map of Internet Gateways keyed by an arbitrary unique identifier. |
| `egress_only_internet_gateways` | `map(object)` | `{}` | Map of IPv6 Egress-Only Internet Gateways keyed by an arbitrary unique identifier. |

### `internet_gateways` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Name tag applied to the Internet Gateway; non-empty and at most 255 characters (validated client-side). |
| `vpc_id` | `string` | — | VPC ID to attach the Internet Gateway to (typically from `aws/vpc` outputs). Omit to create a detached gateway. Must be unique across entries (AWS allows at most one IGW per VPC; validated client-side). |
| `tags` | `map(string)` | `{}` | Tags; merged with `Name = name` (`Name` wins on collision; consumer tags win on any other key). |

### `egress_only_internet_gateways` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Name tag applied to the Egress-Only Internet Gateway; non-empty and at most 255 characters (validated client-side). |
| `vpc_id` | `string` | — | VPC ID to attach the EIGW to (required; VPC must have an IPv6 CIDR block). Must be unique across entries (AWS allows at most one EIGW per VPC; validated client-side). |
| `tags` | `map(string)` | `{}` | Tags; merged with `Name = name` (`Name` wins on collision; consumer tags win on any other key). |

## Outputs

`internet_gateway_ids` — map of IGW key => Internet Gateway ID (`igw-...`).
`internet_gateway_arns` — map of IGW key => Internet Gateway ARN.
`internet_gateway_owner_ids` — map of IGW key => AWS account ID that owns the Internet Gateway.
`egress_only_internet_gateway_ids` — map of EIGW key => Egress-Only Internet Gateway ID (`eigw-...`).

## Example

```hcl
internet_gateways = {
  "main" = {
    name   = "example-igw"
    vpc_id = dependency.vpc.outputs.vpc_ids["main"]
    tags = {
      Environment = "example"
    }
  }
}

egress_only_internet_gateways = {
  "main" = {
    name   = "example-eigw"
    vpc_id = dependency.vpc.outputs.vpc_ids["main"]
    tags = {
      Environment = "example"
    }
  }
}
```

## Notes

- Keys are arbitrary unique identifiers, not resource names — multiple
  gateways can share a `name`; only the key must be unique.
- Do not combine `vpc_id` on `internet_gateways` with a standalone
  `aws_internet_gateway_attachment` resource for the same gateway;
  mixing inline `vpc_id` and standalone attachment resources causes
  perpetual drift.
- An Egress-Only Internet Gateway allows outbound IPv6 traffic from
  private subnets while blocking inbound connections from the internet;
  the target VPC must have an IPv6 CIDR block enabled (e.g.
  `assign_generated_ipv6_cidr_block = true` in `aws/vpc`).
- `aws_egress_only_internet_gateway` does not expose `arn` or `owner_id`
  upstream, so only `egress_only_internet_gateway_ids` is exported for
  EIGWs.
- Pair with `aws/route-table` (`gateway_id` for IGWs,
  `egress_only_gateway_id` for EIGWs) and `aws/nat` (add a Terragrunt
  `dependency` from `nat` on this unit so the IGW exists before public
  NAT gateways are created and outlives them on destroy).

## Import

`aws_internet_gateway` — Internet Gateway ID only: `igw-xxxxx`.
`aws_egress_only_internet_gateway` — Egress-Only Internet Gateway ID only: `eigw-xxxxx`.
