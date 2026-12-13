# aws/api-gateway-vpc-link

Map-keyed module for API Gateway VPC links: REST API (v1) links that
target a network load balancer and HTTP API (v2) links that attach to
subnets and security groups. Each entry declares its `type`.

## Behaviour notes

- `type = "REST"` creates one `aws_api_gateway_vpc_link`; the link targets
  a network load balancer (`target_arns`, exactly one — AWS currently
  supports one target). Target changes replace the link.
- `type = "HTTP"` creates one `aws_apigatewayv2_vpc_link`; the link takes
  the subnets and security groups that can reach the private integration.
  Changing either replaces the link.
- VPC links are referenced by APIs and integrations created elsewhere
  (`aws/api-gateway-rest` and `aws/api-gateway` take the link ID as
  `connection_id` with `connection_type = "VPC_LINK"`). Detach those
  integrations before replacing or deleting a link.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `vpc_links` | `map(object)` | `{}` | Map of VPC links keyed by an arbitrary unique ID. |

### `vpc_links` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Link name (validated non-blank; HTTP links at most 128 characters). Required. |
| `type` | `string` | — | `REST` or `HTTP` (validated). Required. |
| `description` | `string` | `null` | REST link description; rejected on HTTP links. |
| `target_arns` | `list(string)` | `[]` | REST link target — exactly one network load balancer ARN (validated). |
| `subnet_ids` | `list(string)` | `[]` | HTTP link subnets; at least one (validated). |
| `security_group_ids` | `list(string)` | `[]` | HTTP link security groups; at least one (validated). |
| `tags` | `map(string)` | `{}` | Tags; merged with `Name = name`. |

## Outputs

| Name | Description |
|---|---|
| `vpc_link_ids` | Map of link key => link ID (feed `connection_id` in the API modules). |
| `vpc_link_arns` | Map of link key => link ARN. |
| `vpc_link_names` | Map of link key => link name. |

## Example

```hcl
vpc_links = {
  "rest-api" = {
    name        = "example-rest"
    type        = "REST"
    description = "Private integration for the REST API"
    target_arns = [dependency.alb.outputs.lb_arns["internal"]]
  }

  "http-api" = {
    name               = "example-http"
    type               = "HTTP"
    subnet_ids         = [for k in ["private-a", "private-b"] : dependency.subnet.outputs.subnet_ids[k]]
    security_group_ids = [dependency.security_group.outputs.security_group_ids["vpc-link"]]
  }
}
```

An HTTP API integration references the link by ID:

```hcl
integrations = {
  "backend" = {
    integration_type = "HTTP_PROXY"
    integration_uri  = dependency.alb.outputs.lb_listener_arns["internal.http"]
    connection_type  = "VPC_LINK"
    connection_id    = dependency.vpc_link.outputs.vpc_link_ids["http-api"]
  }
}
```

REST API integrations do the same through `aws/api-gateway-rest`
`methods.integration` with `connection_type = "VPC_LINK"`.

## Notes

- Keys are arbitrary unique identifiers, not link names.
- A REST link targets a network load balancer ARN; changing the target
  group behind that NLB does not touch the link, but pointing the link at
  a different NLB replaces it.
- VPC links are IPv4; HTTP link subnets need enough free addresses for
  the link's elastic network interfaces, and the security groups must
  allow traffic from the link to the integration target.
- API Gateway v1 and v2 links are separate resources; the same key map
  can hold both, and outputs merge by key.

## Import

```hcl
import {
  to = aws_api_gateway_vpc_link.rest["rest-api"]
  id = "abcde12345"
}

import {
  to = aws_apigatewayv2_vpc_link.http["http-api"]
  id = "aabbccddee"
}
```

Both resource types import by link ID.
