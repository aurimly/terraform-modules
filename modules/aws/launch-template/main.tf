resource "aws_launch_template" "launch_template" {
  for_each = var.launch_templates

  name        = each.value.name
  name_prefix = each.value.name_prefix
  description = each.value.description

  image_id      = each.value.image_id
  instance_type = each.value.instance_type
  key_name      = each.value.key_name
  kernel_id     = each.value.kernel_id
  ram_disk_id   = each.value.ram_disk_id

  vpc_security_group_ids = length(each.value.vpc_security_group_ids) > 0 ? each.value.vpc_security_group_ids : null
  security_group_names   = length(each.value.security_group_names) > 0 ? each.value.security_group_names : null

  user_data = each.value.user_data != null ? base64encode(each.value.user_data) : null

  ebs_optimized                        = each.value.ebs_optimized
  disable_api_termination              = each.value.disable_api_termination
  disable_api_stop                     = each.value.disable_api_stop
  instance_initiated_shutdown_behavior = each.value.instance_initiated_shutdown_behavior
  default_version                      = each.value.default_version
  update_default_version               = each.value.update_default_version

  dynamic "block_device_mappings" {
    for_each = each.value.block_device_mappings

    content {
      device_name  = block_device_mappings.key
      no_device    = block_device_mappings.value.no_device
      virtual_name = block_device_mappings.value.virtual_name

      dynamic "ebs" {
        for_each = block_device_mappings.value.ebs != null ? [block_device_mappings.value.ebs] : []

        content {
          delete_on_termination      = ebs.value.delete_on_termination
          encrypted                  = ebs.value.encrypted
          iops                       = ebs.value.iops
          kms_key_id                 = ebs.value.kms_key_id
          snapshot_id                = ebs.value.snapshot_id
          throughput                 = ebs.value.throughput
          volume_initialization_rate = ebs.value.volume_initialization_rate
          volume_size                = ebs.value.volume_size
          volume_type                = ebs.value.volume_type
        }
      }
    }
  }

  dynamic "metadata_options" {
    for_each = each.value.metadata_options != null ? [each.value.metadata_options] : []

    content {
      http_endpoint               = metadata_options.value.http_endpoint
      http_protocol_ipv6          = metadata_options.value.http_protocol_ipv6
      http_put_response_hop_limit = metadata_options.value.http_put_response_hop_limit
      http_tokens                 = metadata_options.value.http_tokens
      instance_metadata_tags      = metadata_options.value.instance_metadata_tags
    }
  }

  dynamic "iam_instance_profile" {
    for_each = each.value.iam_instance_profile != null ? [each.value.iam_instance_profile] : []

    content {
      name = iam_instance_profile.value.name
      arn  = iam_instance_profile.value.arn
    }
  }

  dynamic "placement" {
    for_each = each.value.placement != null ? [each.value.placement] : []

    content {
      affinity                = placement.value.affinity
      availability_zone       = placement.value.availability_zone
      group_id                = placement.value.group_id
      group_name              = placement.value.group_name
      host_id                 = placement.value.host_id
      host_resource_group_arn = placement.value.host_resource_group_arn
      partition_number        = placement.value.partition_number
      spread_domain           = placement.value.spread_domain
      tenancy                 = placement.value.tenancy
    }
  }

  dynamic "cpu_options" {
    for_each = each.value.cpu_options != null ? [each.value.cpu_options] : []

    content {
      amd_sev_snp           = cpu_options.value.amd_sev_snp
      core_count            = cpu_options.value.core_count
      nested_virtualization = cpu_options.value.nested_virtualization
      threads_per_core      = cpu_options.value.threads_per_core
    }
  }

  dynamic "credit_specification" {
    for_each = each.value.credit_specification != null ? [each.value.credit_specification] : []

    content {
      cpu_credits = credit_specification.value.cpu_credits
    }
  }

  dynamic "monitoring" {
    for_each = each.value.monitoring != null ? [each.value.monitoring] : []

    content {
      enabled = monitoring.value.enabled
    }
  }

  dynamic "instance_market_options" {
    for_each = each.value.instance_market_options != null ? [each.value.instance_market_options] : []

    content {
      market_type = instance_market_options.value.market_type

      dynamic "spot_options" {
        for_each = instance_market_options.value.spot_options != null ? [instance_market_options.value.spot_options] : []

        content {
          block_duration_minutes         = spot_options.value.block_duration_minutes
          instance_interruption_behavior = spot_options.value.instance_interruption_behavior
          max_price                      = spot_options.value.max_price
          spot_instance_type             = spot_options.value.spot_instance_type
          valid_until                    = spot_options.value.valid_until
        }
      }
    }
  }

  dynamic "capacity_reservation_specification" {
    for_each = each.value.capacity_reservation_specification != null ? [each.value.capacity_reservation_specification] : []

    content {
      capacity_reservation_preference = capacity_reservation_specification.value.capacity_reservation_preference

      dynamic "capacity_reservation_target" {
        for_each = capacity_reservation_specification.value.capacity_reservation_target != null ? [capacity_reservation_specification.value.capacity_reservation_target] : []

        content {
          capacity_reservation_id                 = capacity_reservation_target.value.capacity_reservation_id
          capacity_reservation_resource_group_arn = capacity_reservation_target.value.capacity_reservation_resource_group_arn
        }
      }
    }
  }

  dynamic "hibernation_options" {
    for_each = each.value.hibernation_options != null ? [each.value.hibernation_options] : []

    content {
      configured = hibernation_options.value.configured
    }
  }

  dynamic "enclave_options" {
    for_each = each.value.enclave_options != null ? [each.value.enclave_options] : []

    content {
      enabled = enclave_options.value.enabled
    }
  }

  dynamic "maintenance_options" {
    for_each = each.value.maintenance_options != null ? [each.value.maintenance_options] : []

    content {
      auto_recovery = maintenance_options.value.auto_recovery
    }
  }

  dynamic "private_dns_name_options" {
    for_each = each.value.private_dns_name_options != null ? [each.value.private_dns_name_options] : []

    content {
      enable_resource_name_dns_a_record    = private_dns_name_options.value.enable_resource_name_dns_a_record
      enable_resource_name_dns_aaaa_record = private_dns_name_options.value.enable_resource_name_dns_aaaa_record
      hostname_type                        = private_dns_name_options.value.hostname_type
    }
  }

  dynamic "network_performance_options" {
    for_each = each.value.network_performance_options != null ? [each.value.network_performance_options] : []

    content {
      bandwidth_weighting = network_performance_options.value.bandwidth_weighting
    }
  }

  dynamic "tag_specifications" {
    for_each = each.value.tag_specifications

    content {
      resource_type = tag_specifications.value.resource_type
      tags          = tag_specifications.value.tags
    }
  }

  tags = merge(each.value.tags, each.value.name != null ? { Name = each.value.name } : {})
}
