# cloudflare/spectrum

Map-keyed module for Cloudflare Spectrum applications
(`cloudflare_spectrum_application`): protocol, DNS record, and origin
configuration — direct origins, DNS-resolved origins, port ranges, edge
IP allocation, TLS/proxy/Argo settings, and Spectrum-for-Workers origins.

Researched against provider 5.29.0; the `required_providers` floor stays
the repo-wide cloudflare `>= 5.0.0`, but this module's **effective
provider minimum is 5.26.0** — see the note below.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `zone_id` | `string` | `""` | Fallback zone ID used when an application omits its own `zone_id`. Must be set if any application omits it. |
| `applications` | `map(object)` | — | Applications, keyed by an arbitrary unique ID. |

### `applications` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `zone_id` | `string` | `null` | Zone override; falls back to `zone_id` (validated — one of the two must be set). |
| `protocol` | `string` | — | e.g. `tcp/22` or a range `tcp/1000-2000`. |
| `dns` | `object` | — | Required — `{name (required, validated non-blank), type}`; type `CNAME` or `ADDRESS` (case-insensitive, provider-validated). |
| `origin_direct` | `list(string)` | `null` | Direct origin addresses, e.g. `tcp://203.0.113.1:8080`. |
| `origin_dns` | `object` | `null` | `{name, ttl, type}` — resolved origin. `ttl` must be ≥ 600 (provider-validated); `type` is `""` (combined A/AAAA), `A`, `AAAA` or `SRV`. |
| `origin_port` | `any` | `null` | Single port (`8080`) or range string (`"8080-8090"`) — the range form must match the port count of the `protocol` range (API rule). |
| `origin_worker_id` | `string` | `null` | Spectrum-for-Workers origin: a Cloudflare Worker as the origin. Mutually exclusive with `origin_direct`, `origin_dns`, `origin_port`, `proxy_protocol` and `argo_smart_routing` (validated; the provider documents the exclusivity but enforces none of it in code). |
| `virtual_network_id` | `string` | `null` | Virtual network the origin is reachable through. |
| `traffic_type` | `string` | `null` | `direct`, `http`, `https` or `worker` (the `worker` value pairs with `origin_worker_id`). |
| `tls` | `string` | `null` | `off` (provider default), `flexible`, `full` or `strict`. |
| `proxy_protocol` | `string` | `null` | `off` (provider default), `v1`, `v2` or `simple`. |
| `argo_smart_routing` | `bool` | `null` | Argo Smart Routing (provider default `false`; documented for TCP or UDP applications). |
| `ip_firewall` | `bool` | `null` | Customer IP firewalling (TCP applications only per provider docs). |
| `edge_ips` | `object` | `null` | `{type (dynamic/static), connectivity (all/ipv4/ipv6), ips}`. `type = "static"` requires at least one customer-owned IP in `ips` (validated); `static` is only valid with `ADDRESS` DNS names, `dynamic` only with `CNAME`. |

Every application needs at least one origin source — `origin_direct`,
`origin_dns` or `origin_worker_id` (validated, module-imposed). Setting
both `origin_direct` and `origin_dns` is allowed: the provider enforces
no exclusivity between them.

## Outputs

| Name | Description |
|---|---|
| `application_ids` | Spectrum application IDs, keyed by key. |
| `application_dns_names` | DNS name each application is served on, keyed by key. |

## Provider

This module only declares `required_providers` (`cloudflare/cloudflare`,
floor `>= 5.0.0`), never a `provider {}` block. Configure the provider
(API token) at the consumer's Terragrunt unit and pin the exact version
at the root.

## Behavior notes

- **Effective provider minimum 5.26.0**: the worker-origin attributes
  (`origin_worker_id`, `traffic_type = "worker"`) first exist at provider
  5.26.0, and `virtual_network_id` at ≤ 5.20.0. They are plain resource
  attributes in this module, so `tofu validate` fails with `Unsupported
  argument` on any older provider — whether or not values are set. A
  consumer pinned between 5.1.0 and 5.25.0 gets this validate-time error
  rather than an init-time version error. (Researched against 5.29.0;
  the worker-origin facts were verified by schema bisect at 5.25.0/5.26.0
  and the exact-5.0.0 release additionally marks `id` required-in-config,
  fixed to Computed in 5.1.0.)
- **Worker origins**: only supported for TCP applications with
  `traffic_type = "worker"`, and `tls` may only be `off` or `flexible`
  (provider-documented API constraints — not validated here).
- **Argo Smart Routing** is documented for TCP or UDP applications.

## Import

`cloudflare_spectrum_application` ← `<zone_id>/<app_id>`.

## Example

```hcl
module "spectrum" {
  source = "git::ssh://git@github.com/example/terraform-modules.git//modules/cloudflare/spectrum?ref=v2.79.0"

  zone_id = "023e105f4ecef8ad9ca31a8372d0c353"

  applications = {
    "ssh" = {
      protocol = "tcp/22"
      dns = {
        name = "ssh.example.example"
        type = "CNAME"
      }
      origin_direct = ["tcp://203.0.113.1:22"]
    }
    "web" = {
      protocol = "tcp/1000-2000"
      dns = {
        name = "web.example.example"
        type = "CNAME"
      }
      origin_dns = {
        name = "origin.example.example"
        ttl  = 600
      }
      origin_port = "8080-8090"
      edge_ips = {
        type         = "dynamic"
        connectivity = "all"
      }
    }
    "db-worker" = {
      protocol = "tcp/3306"
      dns = {
        name = "db.example.example"
        type = "CNAME"
      }
      origin_worker_id = "e6ec9c4045884bf0b1f2f8e1bfa4d3a9"
      traffic_type     = "worker"
      tls              = "flexible"
    }
  }
}
```
