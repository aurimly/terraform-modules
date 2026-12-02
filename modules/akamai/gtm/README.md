# akamai/gtm

Map-keyed module for Akamai Global Traffic Management: one GTM domain
(`akamai_gtm_domain`) with its datacenters (`akamai_gtm_datacenter`),
properties (`akamai_gtm_property`), and resources (`akamai_gtm_resource`).
Properties and resources reference in-module datacenters by key, or carry
a raw external datacenter ID.

Researched against provider 12.x source; the `required_providers` floor
stays the repo-wide akamai `>= 12.0.0`.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `domain` | `object` | — | The domain — one object, one domain per module instance. See below. |
| `datacenters` | `map(object)` | `{}` | Datacenters of the domain, keyed by an arbitrary unique ID. |
| `properties` | `map(object)` | `{}` | Properties of the domain, keyed by an arbitrary unique ID. |
| `resources` | `map(object)` | `{}` | Resources of the domain, keyed by an arbitrary unique ID. |

### `domain` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Domain name; unique. Immutable after creation (a rename recreates the domain). |
| `type` | `string` | — | `basic`, `full`, `weighted`, `static` or `failover-only` (case-insensitive — validated). |
| `contract` | `string` | — | Contract ID (`ctr_` prefix accepted). Required unconditionally — the provider needs it on create and on name change. |
| `group` | `string` | — | Group ID (`grp_` prefix accepted). Required unconditionally — same as contract. |
| `comment` | `string` | `null` | Provider default "Managed by Terraform". |
| `cname_coalescing_enabled` | `bool` | `null` | Coalesce CNAMEs in responses. |
| `default_error_penalty` | `number` | `null` | Default error penalty for the domain. |
| `default_timeout_penalty` | `number` | `null` | Default timeout penalty for the domain. |
| `email_notification_list` | `set(string)` | `null` | Addresses notified on domain changes. |
| `end_user_mapping_enabled` | `bool` | `null` | End-user mapping control. |
| `load_feedback` | `bool` | `null` | Whether real-time load feedback influences balancing. |
| `load_imbalance_percentage` | `number` | `null` | Allowed load imbalance percentage. |
| `default_ssl_client_certificate` | `string` | `null` | Default client certificate for servermonitor requests. |
| `default_ssl_client_private_key` | `string` | `null` | Private key for the client certificate (sensitive). |
| `sign_and_serve` | `bool` | `null` | Enable DNSSEC sign-and-serve for the domain. |
| `sign_and_serve_algorithm` | `string` | `null` | One of `ECDSA_P256_SHA256`, `ECDSA_P384_SHA384`, `ED448`, `ED25519`, `RSA_SHA1`, `RSA_SHA256`, `RSA_SHA512` (case-sensitive — validated; the provider does not validate it itself). |
| `wait_on_complete` | `bool` | `null` | Wait for change propagation (provider default `true`). |

### `datacenters` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `nickname` | `string` | — | Human-readable datacenter name; **required** — the provider reads it unconditionally at create (validated non-blank). |
| `clone_of` | `number` | `null` | Numeric datacenter ID of an existing datacenter to clone — must already exist; the module does not imply creation ordering for it. |
| `city`, `state_or_province`, `country`, `continent` | `string` | `null` | Geographic address fields. |
| `latitude`, `longitude` | `number` | `null` | Geographic coordinates. |
| `cloud_server_host_header_override` | `string` | `null` | Host header override for cloud-server targeting. |
| `cloud_server_targeting` | `string` | `null` | Cloud-server targeting behavior. |
| `default_load_object` | `object` | `null` | At most one — `{load_object (required), load_object_port, load_servers (list of string)}`. |
| `wait_on_complete` | `bool` | `null` | Provider default `true`. |

`datacenter_id` (numeric) and `virtual` are computed; `datacenter_id` is
exposed through the `datacenter_ids` output.

### `properties` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Property name; unique within the domain. Immutable after creation (a rename recreates the property). |
| `type` | `string` | — | Property type (e.g. `weighted`, `static`, `failover-only`, `ranked-failover`, `asmg`, `cdsv`, `physical`). Not immutable — a type change updates in place, but must respect the traffic-target matrix (below). |
| `score_aggregation_type` | `string` | — | Required by the API (e.g. `sum`). |
| `handout_limit` | `number` | — | Required by the API. |
| `handout_mode` | `string` | — | Required by the API. |
| `traffic_targets` | `list(object)` | `null` | See below. Non-static types require at least one; `static` must not have any (validated). |
| `liveness_tests` | `list(object)` | `null` | See below. |
| `static_rr_set` | `list(object)` | `null` | Static record sets for static properties: `{type (required), ttl (required), rdata (required list of string)}`. |
| `state_change_notification_webhook` | `object` | `null` | At most one — `{format, url}`; `format` is `JSONCompact`, `JSONPretty` or `SlackMarkdown` (case-sensitive, provider-validated). |
| `ipv6`, `dynamic_ttl`, `failover_delay`, `failback_delay`, `ghost_demand_reporting`, `load_imbalance_percentage`, `map_name`, `backup_cname`, `backup_ip`, `balance_by_download_score`, `comments`, `cname`, `health_max`, `health_multiplier`, `health_threshold`, `max_unreachable_penalty`, `min_live_fraction`, `stickiness_bonus_constant`, `stickiness_bonus_percentage`, `unreachable_threshold`, `use_computed_targets`, `wait_on_complete` | — | `null` | Pass-through tuning fields. `dynamic_ttl` must be 30–3600 seconds (validated); `cname` is optional-computed. |

### `traffic_targets` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `datacenter_key` | `string` | `null` | A key of `datacenters` — the resolved `datacenter_id` wins over a raw `datacenter_id` when both are set. |
| `datacenter_id` | `number` | `null` | Raw numeric ID of an existing datacenter managed outside this module (e.g. UI-created or another module instance). |
| `enabled` | `bool` | `null` | Whether the target receives traffic. |
| `weight` | `number` | `null` | Balancing weight. |
| `servers` | `set(string)` | `null` | Server addresses for the target. |
| `handout_cname` | `string` | `null` | CNAME handed out instead of the datacenter's address. |
| `precedence` | `number` | `null` | Target precedence (failover ordering). |

Every target must resolve to a datacenter: a valid `datacenter_key` or a
raw `datacenter_id` (validated — an unknown key fails even when a raw
`datacenter_id` is present, so a typo cannot be silently masked by the
fallback). For `ranked-failover` properties the provider additionally
requires at least one target and rejects duplicate lowest-precedence
("primary") targets at plan.

### `liveness_tests` object

`{name (required), test_interval (required), test_object_protocol
(required), test_timeout (required), test_object, test_object_port,
test_object_username, test_object_password, http_method, http_request_body,
http_headers ({name, value}), http_error3xx, http_error4xx, http_error5xx,
answers_required, resource_type, recursion_requested, request_string,
response_string, disabled, disable_nonstandard_port_warning, error_penalty,
timeout_penalty, peer_certificate_verification, pre_2023_security_posture,
ssl_client_certificate, ssl_client_private_key, alternate_ca_certificates}`.
`test_object` is required by the provider when `test_object_protocol` is
`HTTP`, `HTTPS` or `FTP`; `test_object_password` and
`ssl_client_private_key` are sensitive.

### `resources` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Resource name; unique within the domain. |
| `type` | `string` | — | Resource type (e.g. `download-score`, `netwait` or `static`); no provider enum. |
| `aggregation_type` | `string` | — | e.g. `median` or `latest`; no provider enum. |
| `resource_instances` | `list(object)` | `null` | `{datacenter_key, datacenter_id, use_default_load_object, load_object, load_object_port, load_servers (set of string)}` — the datacenter resolves the same way as traffic targets (key wins; validated). |
| `host_header`, `least_squares_decay`, `upper_bound`, `description`, `leader_string`, `constrained_property`, `load_imbalance_percentage`, `max_u_multiplicative_increment`, `decay_rate` | — | `null` | Pass-through tuning fields. `constrained_property` is a raw property name of an existing property — must already exist; the module does not imply creation ordering for it. |

## Outputs

| Name | Description |
|---|---|
| `domain_name` | The managed domain name (scalar — the module owns one domain). |
| `datacenter_ids` | Numeric datacenter IDs, keyed by key — the numbers external GTM objects need to reference datacenters. |
| `property_ids` | Property IDs (`<domain>:<name>`), keyed by key. |
| `resource_ids` | Resource IDs (`<domain>:<name>`), keyed by key. |

## Provider

This module only declares `required_providers` (`akamai/akamai`, floor
`>= 12.0.0`), never a `provider {}` block. Configure the provider
(`.edgerc` credentials) at the consumer's Terragrunt unit and pin the
exact version at the root.

## Behavior notes

- **One domain per instance**: `domain` is a single object — a GTM domain
  is heavyweight, account-wide infra, and datacenter-ID resolution stays
  domain-internal. Multiple domains = multiple module instances.
  An attach-only mode (managing children of a UI-created domain without
  importing it) is deliberately not provided — it would forfeit the
  destroy-ordering edge — so adopt a UI-created domain by importing it
  first (see Import).
- **Destroy ordering**: every child carries the managed domain's name
  attribute, so Terraform destroys datacenters, properties and resources
  before the domain. The domain delete submits a delete request and polls
  status (hard 300-second poll; it ignores `wait_on_complete` — only
  create/update honour it), and the API only accepts it once the domain
  is empty — the ordering edge makes the module destroy in that order.
- **Guarded deletes**: the domain and property resources carry
  `prevent_destroy`. To destroy them, lift the flag in the module source
  for one apply and re-add it after. Note `name` is immutable on both — a
  rename is a destroy+create and is refused at plan by `prevent_destroy`
  until the flag is lifted.
- **Datacenter delete**: deleting a datacenter that is still referenced by
  property traffic targets surfaces the API error at apply — remove the
  traffic target first.
- **Traffic-target matrix**: static properties must not have traffic
  targets; every other type requires at least one (validated at plan —
  the API would reject them at create). `ranked-failover` additionally
  requires unique lowest-precedence targets (provider-enforced at plan).
- **Tainted creates**: a property create that fails to propagate marks
  the resource tainted (provider-side) — the next apply deletes and
  recreates it.
- **Out of scope**: the map-type GTM resources (`akamai_gtm_asmap`,
  `akamai_gtm_cidrmap`, `akamai_gtm_geomap`), GTM data sources
  (`akamai_gtm_domains`, `akamai_gtm_default_datacenter`,
  `akamai_gtm_datacenters` — consumer-side lookups), and GTM property
  activation (GTM properties hand out CNAMEs; no separate activation
  resource exists).

## Import

```
akamai_gtm_domain.domain   ← <domain>[,<groupID>[,<contractID>]]
akamai_gtm_datacenter.datacenter["<key>"] ← <domain>:<datacenterID>
akamai_gtm_property.property["<key>"]     ← <domain>:<name>
akamai_gtm_resource.gtm_resource["<key>"] ← <domain>:<name>
```

## Example

```hcl
module "gtm" {
  source = "git::ssh://git@github.com/example/terraform-modules.git//modules/akamai/gtm?ref=v2.79.0"

  domain = {
    name     = "example-domain"
    type     = "weighted"
    contract = "ctr_1-AB12"
    group    = "grp_12345"
    comment  = "managed gtm domain"
  }

  datacenters = {
    "dc-a" = {
      nickname  = "example-dc-a"
      city      = "Ashburn"
      country   = "US"
      continent = "NA"
      latitude  = 39.04
      longitude = -77.49
    }
    "dc-b" = {
      nickname  = "example-dc-b"
      city      = "Frankfurt"
      country   = "DE"
      continent = "EU"
      latitude  = 50.11
      longitude = 8.68
    }
  }

  properties = {
    "api-weighted" = {
      name                   = "example-api"
      type                   = "weighted"
      score_aggregation_type = "sum"
      handout_limit          = 1
      handout_mode           = "performRatio"
      traffic_targets = [
        {
          datacenter_key = "dc-a"
          enabled        = true
          weight         = 80
          precedence     = 1
        },
        {
          datacenter_key = "dc-b"
          enabled        = true
          weight         = 20
          precedence     = 2
        }
      ]
      liveness_tests = [
        {
          name                 = "example-health"
          test_interval        = 60
          test_object_protocol = "HTTP"
          test_object          = "/health"
          test_timeout         = 25.0
        }
      ]
    }
  }

  resources = {
    "download-score" = {
      name             = "example-score"
      type             = "download-score"
      aggregation_type = "median"
      resource_instances = [
        {
          datacenter_key = "dc-a"
        }
      ]
    }
  }
}
```
