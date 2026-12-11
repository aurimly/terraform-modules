# aws/msk

Map-keyed module for Amazon MSK: provisioned clusters and their configuration
versions, serverless clusters, broker node groups, client authentication,
encryption, logging, open monitoring, and rebalancing status.

> **Provider floor** — verified against the `aws` provider 6.75.0. Pin the
> provider at your root; the blocks used here are stable across recent 6.x
> releases.

## Behaviour notes

- Changing `broker_node_group_info.client_subnets`, its security-group
  membership, `instance_type`, `storage_mode` or `kafka_version` can force
  replacement or a long in-place update. Review the plan before applying.
- AWS rejects enabling `public_access` at cluster creation. Add
  `connectivity_info.public_access` on a later apply.
- `number_of_broker_nodes` must be a multiple of the number of client subnets
  (validated client-side).
- When `configuration_key` is set without `configuration_revision`, the
  revision defaults to the configuration's `latest_revision`. That value is
  unknown until the configuration is created, so the first apply updates the
  cluster once; pin `configuration_revision` to avoid the follow-up update.
- Serverless clusters require at least two subnets in different Availability
  Zones and accept up to five security groups.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `configurations` | `map(object)` | `{}` | Map of MSK configuration versions keyed by an arbitrary unique identifier. |
| `clusters` | `map(object)` | `{}` | Map of provisioned clusters keyed by an arbitrary unique identifier. |
| `serverless_clusters` | `map(object)` | `{}` | Map of serverless clusters keyed by an arbitrary unique identifier. |

### `configurations` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Configuration name, 1-64 characters of alphanumerics and hyphens. |
| `description` | `string` | `null` | Configuration description. |
| `kafka_versions` | `set(string)` | `[]` | Kafka versions that can use the configuration; omitted when empty. |
| `server_properties` | `string` | — | Kafka server properties. |

### `clusters` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `cluster_name` | `string` | — | Cluster name, 1-64 characters of alphanumerics and hyphens. |
| `kafka_version` | `string` | — | Apache Kafka version. |
| `number_of_broker_nodes` | `number` | — | Broker count; a multiple of the client-subnet count. |
| `enhanced_monitoring` | `string` | `DEFAULT` | `DEFAULT`, `PER_BROKER`, `PER_TOPIC_PER_BROKER`, `PER_TOPIC_PER_PARTITION`. |
| `storage_mode` | `string` | `null` | `LOCAL` or `TIERED`; null uses the provider default. |
| `tags` | `map(string)` | `{}` | Tags; merged with `Name = cluster_name`. |
| `broker_node_group_info` | `object` | — | Required: `client_subnets`, `instance_type`, `security_groups`, `az_distribution` (`DEFAULT`), optional `connectivity_info` and `storage_info`. |
| `client_authentication` | `object` | `null` | `unauthenticated`, `sasl` (`iam`, `scram`), `tls` (`certificate_authority_arns`). |
| `configuration_key` | `string` | `null` | Key of an in-module entry in `configurations`. Set at most one of `configuration_key` or `configuration_arn`. |
| `configuration_arn` | `string` | `null` | ARN of an existing configuration outside this module; requires `configuration_revision`. |
| `configuration_revision` | `number` | `null` | Configuration revision; defaults to the in-module configuration's latest revision when `configuration_key` is used, and is required with `configuration_arn`. |
| `encryption_info` | `object` | `null` | `encryption_at_rest_kms_key_arn`, `encryption_in_transit` (`client_broker`, `in_cluster`). |
| `logging_info` | `object` | `null` | `broker_logs` with `cloudwatch_logs`, `firehose` and `s3` entries (`enabled` required on each). |
| `open_monitoring` | `object` | `null` | `prometheus` with optional `jmx_exporter` and `node_exporter` (`enabled_in_broker`). |
| `rebalancing` | `object` | `null` | `status` (`ACTIVE` or `PAUSED`). |
| `timeouts` | `object` | `null` | Optional `create`, `update`, `delete` timeouts. |

`broker_node_group_info` details:

| Attribute | Type | Default | Description |
|---|---|---|---|
| `client_subnets` | `set(string)` | — | Subnets for the brokers; at least one. |
| `instance_type` | `string` | — | Broker instance type, for example `kafka.m7g.large`. |
| `security_groups` | `set(string)` | — | Security groups attached to the brokers. |
| `az_distribution` | `string` | `DEFAULT` | Only `DEFAULT` is supported. |
| `connectivity_info` | `object` | `null` | `network_type` (`IPV4` or `DUAL`), `public_access.type`, and `vpc_connectivity.client_authentication`. |
| `storage_info` | `object` | `null` | `ebs_storage_info.volume_size` and `provisioned_throughput` (`enabled`, `volume_throughput`). |

### `serverless_clusters` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `cluster_name` | `string` | — | Cluster name, 1-64 characters of alphanumerics and hyphens. |
| `subnet_ids` | `set(string)` | — | At least two subnets, one per Availability Zone. |
| `security_group_ids` | `set(string)` | `[]` | Up to five security groups; omitted when empty (MSK assigns the default). |
| `sasl_iam_enabled` | `bool` | `true` | Enable SASL/IAM client authentication. |
| `tags` | `map(string)` | `{}` | Tags; merged with `Name = cluster_name`. |
| `timeouts` | `object` | `null` | Optional `create` and `delete` timeouts. |

## Outputs

`configuration_arns`, `configuration_latest_revisions` — configuration key => ARN / latest revision.
`cluster_arns`, `cluster_uuids`, `current_kafka_versions` — cluster key => ARN / UUID / current Kafka version.
`bootstrap_brokers`, `bootstrap_brokers_tls`, `bootstrap_brokers_sasl_iam`, `bootstrap_brokers_sasl_scram` — cluster key => bootstrap broker strings.
`bootstrap_brokers_public_tls`, `bootstrap_brokers_public_sasl_iam`, `bootstrap_brokers_public_sasl_scram` — cluster key => public bootstrap broker strings.
`bootstrap_brokers_tls_ipv6`, `bootstrap_brokers_sasl_iam_ipv6`, `bootstrap_brokers_sasl_scram_ipv6` — cluster key => IPv6 bootstrap broker strings.
`zookeeper_connect_strings` — cluster key => ZooKeeper connection string.
`serverless_cluster_arns`, `serverless_cluster_uuids`, `serverless_bootstrap_brokers_sasl_iam` — serverless cluster key => ARN / UUID / SASL/IAM bootstrap broker string.

## Example

```hcl
configurations = {
  "default" = {
    name              = "example-default"
    kafka_versions    = ["3.8.0"]
    server_properties = "auto.create.topics.enable=false"
  }
}

clusters = {
  "events" = {
    cluster_name           = "example-events"
    kafka_version          = "3.8.0"
    number_of_broker_nodes = 3
    storage_mode           = "TIERED"
    broker_node_group_info = {
      client_subnets  = dependency.vpc.outputs.subnet_ids["private"]
      security_groups = [dependency.security_group.outputs.security_group_ids["msk"]]
      instance_type   = "kafka.m7g.large"
    }
    client_authentication = {
      sasl = { iam = true }
      tls  = { certificate_authority_arns = [dependency.acm.outputs.certificate_arns["msk"]] }
    }
    encryption_info = {
      encryption_at_rest_kms_key_arn = dependency.kms.outputs.key_arns["msk"]
      encryption_in_transit          = { client_broker = "TLS", in_cluster = true }
    }
    configuration_key = "default"
  }
}

serverless_clusters = {
  "light" = {
    cluster_name = "example-light"
    subnet_ids   = dependency.vpc.outputs.subnet_ids["private"]
  }
}
```

## Import

`aws_msk_configuration` — configuration ARN.
`aws_msk_cluster` — cluster ARN.
`aws_msk_serverless_cluster` — cluster ARN.
