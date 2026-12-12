# aws/launch-template

Map-keyed module for EC2 launch templates: AMI and instance type, security
groups, user data, block device mappings, instance metadata options, IAM
instance profile, placement, Spot market options, capacity reservations, and
per-resource launch tags.

> **Provider floor** — requires the `aws` provider >= 6.33.0
> (`cpu_options.nested_virtualization`; `network_performance_options` arrived
> in 6.29.0). Verified against 6.75.0. Pin the provider at your root.

## Behaviour notes

- `user_data` is raw text and is base64-encoded by the module. The provider
  sends `user_data` to the EC2 API verbatim, and the API requires base64.
- `block_device_mappings` is keyed by device name (for example `/dev/xvda`);
  the key becomes `device_name`. Each entry sets exactly one of `ebs`,
  `no_device` or `virtual_name`.
- Set exactly one of `name` or `name_prefix`. Launch template names allow
  alphanumerics and `()./_-`; names are 3-125 characters and prefixes 3-99.
- `default_version` and `update_default_version` conflict; set at most one.
- `vpc_security_group_ids` and `security_group_names` conflict.
- `image_id` also accepts a Systems Manager parameter reference such as
  `resolve:ssm:/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64`.
- Tags are merged with `Name = name` when `name` is set. With `name_prefix`
  the final name is generated at apply time, so no `Name` tag is added.
- `tag_specifications` applies tags to resources created at launch (instances,
  volumes, network interfaces, Spot requests); provider default tags are not
  propagated there, so add them to the relevant entries when needed.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `launch_templates` | `map(object)` | `{}` | Map of launch templates keyed by an arbitrary unique identifier. |

### `launch_templates` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Launch template name. Set this or `name_prefix` (validated). |
| `name_prefix` | `string` | — | Prefix for a generated unique name. Set this or `name`. |
| `description` | `string` | `null` | Launch template description. |
| `image_id` | `string` | — | AMI ID or `resolve:ssm:` parameter reference. Required. |
| `instance_type` | `string` | `null` | EC2 instance type. A template used directly by an Auto Scaling group needs a type here or in the group's overrides. |
| `key_name` | `string` | `null` | EC2 key pair name. |
| `kernel_id` | `string` | `null` | Kernel ID. |
| `ram_disk_id` | `string` | `null` | RAM disk ID. |
| `vpc_security_group_ids` | `list(string)` | `[]` | Security group IDs; conflicts with `security_group_names`. |
| `security_group_names` | `list(string)` | `[]` | Security group names for EC2-Classic; conflicts with `vpc_security_group_ids`. |
| `user_data` | `string` | `null` | Raw user data; the module base64-encodes it. |
| `ebs_optimized` | `bool` | `null` | Launch EBS-optimized instances. |
| `disable_api_termination` | `bool` | `null` | Enable EC2 termination protection. |
| `disable_api_stop` | `bool` | `null` | Enable EC2 stop protection. |
| `instance_initiated_shutdown_behavior` | `string` | `null` | `stop` or `terminate`. |
| `default_version` | `number` | `null` | Default launch template version; conflicts with `update_default_version`. |
| `update_default_version` | `bool` | `null` | Update the default version on each change; conflicts with `default_version`. |
| `block_device_mappings` | `map(object)` | `{}` | Block devices keyed by device name; see below. |
| `metadata_options` | `object` | `null` | IMDS configuration; see below. |
| `iam_instance_profile` | `object` | `null` | `name` or `arn` of the instance profile; see below. |
| `placement` | `object` | `null` | Placement group, tenancy and host settings; see below. |
| `cpu_options` | `object` | `null` | Core count, threads per core, AMD SEV-SNP and nested virtualization; see below. |
| `credit_specification` | `object` | `null` | `cpu_credits` (`standard` or `unlimited`). |
| `monitoring` | `object` | `null` | `enabled` for detailed CloudWatch monitoring. |
| `instance_market_options` | `object` | `null` | Spot market options; see below. |
| `capacity_reservation_specification` | `object` | `null` | Capacity Reservation preference and target; see below. |
| `hibernation_options` | `object` | `null` | `configured` (required inside the block). |
| `enclave_options` | `object` | `null` | `enabled` for Nitro Enclaves. |
| `maintenance_options` | `object` | `null` | `auto_recovery` (`default` or `disabled`). |
| `private_dns_name_options` | `object` | `null` | Hostname records and `hostname_type`; see below. |
| `network_performance_options` | `object` | `null` | `bandwidth_weighting` (`default`, `vpc-1` or `ebs-1`). |
| `tag_specifications` | `map(object)` | `{}` | Launch-time tags keyed by an arbitrary ID; see below. |
| `tags` | `map(string)` | `{}` | Tags; merged with `Name = name` when `name` is set. |

### `block_device_mappings` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `ebs` | `object` | `null` | EBS volume settings; see below. |
| `no_device` | `string` | `null` | Suppress the device inherited from the AMI. |
| `virtual_name` | `string` | `null` | Ephemeral device virtual name. |

Exactly one of `ebs`, `no_device` or `virtual_name` is required per entry.

`ebs` attributes:

| Attribute | Type | Default | Description |
|---|---|---|---|
| `delete_on_termination` | `bool` | `null` | Delete the volume with the instance. |
| `encrypted` | `bool` | `null` | Encrypt the volume. |
| `iops` | `number` | `null` | Provisioned IOPS; `io1`, `io2` or `gp3` only. |
| `kms_key_id` | `string` | `null` | KMS key for encryption. |
| `snapshot_id` | `string` | `null` | Snapshot to create the volume from. |
| `throughput` | `number` | `null` | Throughput in MiB/s (125-2000); `gp3` only. |
| `volume_initialization_rate` | `number` | `null` | Initialization rate in MiB/s (100-300). |
| `volume_size` | `number` | `null` | Volume size in GiB. |
| `volume_type` | `string` | `null` | `standard`, `gp2`, `gp3`, `io1`, `io2`, `st1` or `sc1`. |

### `metadata_options` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `http_endpoint` | `string` | `null` | `enabled` or `disabled`. |
| `http_protocol_ipv6` | `string` | `null` | `enabled` or `disabled`. |
| `http_put_response_hop_limit` | `number` | `null` | 1-64. |
| `http_tokens` | `string` | `null` | `optional` or `required` (IMDSv2). |
| `instance_metadata_tags` | `string` | `null` | `enabled` or `disabled`. |

### `iam_instance_profile` object

Set exactly one of `name` or `arn`.

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | `null` | Instance profile name. |
| `arn` | `string` | `null` | Instance profile ARN. |

### `placement` object

`group_id` and `group_name` conflict; `affinity` accepts `default`/`host`;
`tenancy` accepts `default`/`dedicated`/`host`.

| Attribute | Type | Default | Description |
|---|---|---|---|
| `affinity` | `string` | `null` | Dedicated Host affinity. |
| `availability_zone` | `string` | `null` | Availability Zone. |
| `group_id` | `string` | `null` | Placement group ID; conflicts with `group_name`. |
| `group_name` | `string` | `null` | Placement group name; conflicts with `group_id`. |
| `host_id` | `string` | `null` | Dedicated Host ID. |
| `host_resource_group_arn` | `string` | `null` | Host resource group ARN. |
| `partition_number` | `number` | `null` | Partition number in a partition placement group. |
| `spread_domain` | `string` | `null` | Reserved by AWS. |
| `tenancy` | `string` | `null` | `default`, `dedicated` or `host`. |

### `cpu_options` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `amd_sev_snp` | `string` | `null` | `enabled` or `disabled`. |
| `core_count` | `number` | `null` | CPU cores; at least 1. |
| `nested_virtualization` | `string` | `null` | `enabled` or `disabled`. |
| `threads_per_core` | `number` | `null` | Threads per core; at least 1. |

### `instance_market_options` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `market_type` | `string` | `null` | `spot` (the only supported market). |
| `spot_options` | `object` | `null` | `block_duration_minutes` (60-360 in 60-minute steps), `instance_interruption_behavior` (`hibernate`/`stop`/`terminate`), `max_price`, `spot_instance_type` (`one-time`/`persistent`), `valid_until`. |

### `capacity_reservation_specification` object

`capacity_reservation_target` sets exactly one of `capacity_reservation_id`
or `capacity_reservation_resource_group_arn`. With a target, the preference
must be unset or `capacity-reservations-only`.

| Attribute | Type | Default | Description |
|---|---|---|---|
| `capacity_reservation_preference` | `string` | `null` | `capacity-reservations-only`, `open` or `none`. |
| `capacity_reservation_target` | `object` | `null` | Reservation ID or resource group ARN. |

### `private_dns_name_options` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `enable_resource_name_dns_a_record` | `bool` | `null` | Respond with A records. |
| `enable_resource_name_dns_aaaa_record` | `bool` | `null` | Respond with AAAA records. |
| `hostname_type` | `string` | `null` | `ip-name` or `resource-name`. |

### `tag_specifications` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `resource_type` | `string` | — | `instance`, `volume`, `network-interface` or `spot-instances-request`. |
| `tags` | `map(string)` | `{}` | Tags applied to the launched resource. |

## Outputs

| Name | Description |
|---|---|
| `launch_template_ids` | Map of key => launch template ID (`lt-...`). |
| `launch_template_arns` | Map of key => launch template ARN. |
| `launch_template_names` | Map of key => name (generated name with `name_prefix`). |
| `launch_template_latest_versions` | Map of key => latest version number. |
| `launch_template_default_versions` | Map of key => default version number. |

## Example

```hcl
launch_templates = {
  "web" = {
    name_prefix   = "web-"
    image_id      = "resolve:ssm:/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
    instance_type = "t3.micro"
    key_name      = "example-key"

    vpc_security_group_ids = ["sg-0123456789abcdef0"]
    user_data              = <<-EOT
      #!/bin/bash
      dnf install -y httpd
      systemctl enable --now httpd
    EOT

    metadata_options = {
      http_endpoint = "enabled"
      http_tokens   = "required"
    }

    iam_instance_profile = {
      name = "example-ec2-profile"
    }

    block_device_mappings = {
      "/dev/xvda" = {
        ebs = {
          volume_size = 20
          volume_type = "gp3"
          encrypted   = true
        }
      }
    }

    tag_specifications = {
      "instance" = {
        resource_type = "instance"
        tags          = { Role = "web" }
      }
      "volume" = {
        resource_type = "volume"
        tags          = { Role = "web" }
      }
    }

    tags = {
      Environment = "example"
    }
  }
}
```
