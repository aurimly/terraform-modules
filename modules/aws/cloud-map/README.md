# aws/cloud-map

Map-keyed module for AWS Cloud Map: private DNS, public DNS and HTTP
namespaces, plus services with DNS record configuration. Services resolve
an in-module namespace by key (`namespace_key`) or attach to an existing
namespace ID (`namespace_id`).

## Behaviour notes

- One namespace entry creates one namespace of the declared `type`:
  `PRIVATE_DNS` (`aws_service_discovery_private_dns_namespace`, needs
  `vpc_id`), `PUBLIC_DNS` or `HTTP`. The type is immutable — a change
  replaces the namespace.
- DNS services (`dns_config` set) register Route 53 records under the
  namespace. A service takes one record type (`A`, `AAAA`, `SRV` or
  `CNAME`), or the `A`/`AAAA` pair for dual-stack; types cannot repeat
  and `SRV`/`CNAME` cannot be combined with another type (validated).
  `CNAME` records require `routing_policy = "WEIGHTED"`; multivalue
  answer routing does not support them. TTLs are capped at 2147483647.
- HTTP services (`dns_config` omitted) have no Route 53 records — the
  service sets `type = "HTTP"` and instances are discoverable through the
  `DiscoverInstances` API. ECS Service Connect uses HTTP namespaces; ECS
  service registries use DNS services.
- `namespace_id` accepts a namespace ID (`ns-...`) or a full namespace
  ARN; an ARN is reduced to its ID. Use `namespace_key` for namespaces
  created by this module.
- The module does not manage instances, health checks
  (`health_check_config` / the deprecated `health_check_custom_config`)
  or `force_destroy` (deleting a namespace with registered instances
  fails; clean up instances first, or adopt the namespace elsewhere).

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `namespaces` | `map(object)` | `{}` | Map of namespaces keyed by an arbitrary unique ID. |
| `services` | `map(object)` | `{}` | Map of services keyed by an arbitrary unique ID. |

### `namespaces` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Namespace name (validated non-blank). For DNS namespaces this is the hosted zone domain name. Required. |
| `type` | `string` | — | `PRIVATE_DNS`, `PUBLIC_DNS` or `HTTP` (validated). Required. |
| `vpc_id` | `string` | `null` | VPC ID; required for `PRIVATE_DNS` and rejected on the other types. |
| `description` | `string` | `null` | Namespace description. |
| `tags` | `map(string)` | `{}` | Tags; merged with `Name = name`. |

### `services` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Service name (validated non-blank). Required. |
| `namespace_key` | `string` | `null` | Key of an in-module namespace. Exactly one of `namespace_key`/`namespace_id`. |
| `namespace_id` | `string` | `null` | Existing Cloud Map namespace ID (`ns-...`) or namespace ARN (validated). |
| `description` | `string` | `null` | Service description. |
| `dns_config` | `object` | `null` | DNS record configuration for services in a DNS namespace; see below. |
| `tags` | `map(string)` | `{}` | Tags; merged with `Name = name`. |

### `dns_config` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `routing_policy` | `string` | `MULTIVALUE` | `MULTIVALUE` or `WEIGHTED` (validated). `CNAME` records require `WEIGHTED`. |
| `dns_records` | `map(object)` | — | Records keyed by an arbitrary unique ID. At least one; one record type, or the A/AAAA pair (validated). Required. |

### `dns_records` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `ttl` | `number` | — | Record TTL in seconds, an integer from 0 to 2147483647 (validated). Required. |
| `type` | `string` | — | `A`, `AAAA`, `SRV` or `CNAME` (validated). Required. |

## Outputs

| Name | Description |
|---|---|
| `namespace_ids` | Map of namespace key => namespace ID. |
| `namespace_arns` | Map of namespace key => namespace ARN (feed Service Connect `namespace`). |
| `hosted_zone_ids` | Map of private/public DNS namespace key => Route 53 hosted zone ID. |
| `service_ids` | Map of service key => Cloud Map service ID. |
| `service_arns` | Map of service key => Cloud Map service ARN (feed `aws/ecs-service` `service_registries`). |

## Example

```hcl
namespaces = {
  "internal" = {
    name   = "example.internal"
    type   = "PRIVATE_DNS"
    vpc_id = dependency.vpc.outputs.vpc_ids["main"]
  }

  "connect" = {
    name = "example-connect"
    type = "HTTP"
  }
}

services = {
  "api-dns" = {
    name          = "api"
    namespace_key = "internal"

    dns_config = {
      routing_policy = "MULTIVALUE"
      dns_records = {
        "a" = { ttl = 10, type = "A" }
      }
    }
  }

  "api-connect" = {
    name          = "api-connect"
    namespace_key = "connect"
  }
}
```

The namespace ARN feeds `aws/ecs-service` Service Connect, the service ARN
feeds its Cloud Map registries:

```hcl
services = {
  "api" = {
    # ...
    service_registries = {
      registry_arn   = dependency.cloud_map.outputs.service_arns["api-dns"]
      container_name = "api"
      container_port = 8080
    }
  }
}
```

## Notes

- Keys are arbitrary unique identifiers, not names; names live in each
  entry and are what Cloud Map and ECS reference.
- For namespaces created here, a DNS service must set `dns_config` and an
  HTTP service must omit it (validated). With a literal `namespace_id`
  the namespace type is not visible at plan time; set `dns_config` for
  DNS namespaces and omit it for HTTP ones.
- Service Connect namespaces are HTTP namespaces: create one here, then
  pass its `namespace_arns` entry as `namespace` in
  `aws/ecs-service` `service_connect_configuration`.

## Import

```hcl
import {
  to = aws_service_discovery_private_dns_namespace.namespace["internal"]
  id = "ns-0123456789abcdef0:vpc-0123456789abcdef0"
}

import {
  to = aws_service_discovery_public_dns_namespace.namespace["public"]
  id = "ns-0fedcba9876543210"
}

import {
  to = aws_service_discovery_http_namespace.namespace["connect"]
  id = "ns-0123456789abcdef0"
}

import {
  to = aws_service_discovery_service.service["api"]
  id = "srv-0123456789abcdef0"
}
```

- `aws_service_discovery_private_dns_namespace` ← `<namespace-id>:<vpc-id>`.
- `aws_service_discovery_public_dns_namespace` ← namespace ID.
- `aws_service_discovery_http_namespace` ← namespace ID (`ns-...`).
- `aws_service_discovery_service` ← service ID.
