variable "launch_templates" {
  description = "Map of EC2 launch templates keyed by an arbitrary identifier. Each entry creates one aws_launch_template. Set user_data as raw text; the module base64-encodes it because the provider passes the value to the EC2 API verbatim."
  type = map(object({
    name        = optional(string)
    name_prefix = optional(string)
    description = optional(string)

    image_id      = string
    instance_type = optional(string)
    key_name      = optional(string)
    kernel_id     = optional(string)
    ram_disk_id   = optional(string)

    vpc_security_group_ids = optional(list(string), [])
    security_group_names   = optional(list(string), [])

    user_data                            = optional(string)
    ebs_optimized                        = optional(bool)
    disable_api_termination              = optional(bool)
    disable_api_stop                     = optional(bool)
    instance_initiated_shutdown_behavior = optional(string)
    default_version                      = optional(number)
    update_default_version               = optional(bool)

    block_device_mappings = optional(map(object({
      ebs = optional(object({
        delete_on_termination      = optional(bool)
        encrypted                  = optional(bool)
        iops                       = optional(number)
        kms_key_id                 = optional(string)
        snapshot_id                = optional(string)
        throughput                 = optional(number)
        volume_initialization_rate = optional(number)
        volume_size                = optional(number)
        volume_type                = optional(string)
      }))
      no_device    = optional(string)
      virtual_name = optional(string)
    })), {})

    metadata_options = optional(object({
      http_endpoint               = optional(string)
      http_protocol_ipv6          = optional(string)
      http_put_response_hop_limit = optional(number)
      http_tokens                 = optional(string)
      instance_metadata_tags      = optional(string)
    }))

    iam_instance_profile = optional(object({
      name = optional(string)
      arn  = optional(string)
    }))

    placement = optional(object({
      affinity                = optional(string)
      availability_zone       = optional(string)
      group_id                = optional(string)
      group_name              = optional(string)
      host_id                 = optional(string)
      host_resource_group_arn = optional(string)
      partition_number        = optional(number)
      spread_domain           = optional(string)
      tenancy                 = optional(string)
    }))

    cpu_options = optional(object({
      amd_sev_snp           = optional(string)
      core_count            = optional(number)
      nested_virtualization = optional(string)
      threads_per_core      = optional(number)
    }))

    credit_specification = optional(object({
      cpu_credits = optional(string)
    }))

    monitoring = optional(object({
      enabled = optional(bool)
    }))

    instance_market_options = optional(object({
      market_type = optional(string)
      spot_options = optional(object({
        block_duration_minutes         = optional(number)
        instance_interruption_behavior = optional(string)
        max_price                      = optional(string)
        spot_instance_type             = optional(string)
        valid_until                    = optional(string)
      }))
    }))

    capacity_reservation_specification = optional(object({
      capacity_reservation_preference = optional(string)
      capacity_reservation_target = optional(object({
        capacity_reservation_id                 = optional(string)
        capacity_reservation_resource_group_arn = optional(string)
      }))
    }))

    hibernation_options = optional(object({
      configured = bool
    }))

    enclave_options = optional(object({
      enabled = optional(bool)
    }))

    maintenance_options = optional(object({
      auto_recovery = optional(string)
    }))

    private_dns_name_options = optional(object({
      enable_resource_name_dns_a_record    = optional(bool)
      enable_resource_name_dns_aaaa_record = optional(bool)
      hostname_type                        = optional(string)
    }))

    network_performance_options = optional(object({
      bandwidth_weighting = optional(string)
    }))

    tag_specifications = optional(map(object({
      resource_type = string
      tags          = optional(map(string), {})
    })), {})

    tags = optional(map(string), {})
  }))
  default = {}

  validation {
    condition     = alltrue([for t in var.launch_templates : (t.name == null) != (t.name_prefix == null)])
    error_message = "Each launch template must set exactly one of name or name_prefix."
  }

  validation {
    condition = alltrue([
      for t in var.launch_templates :
      (t.name == null || (length(t.name) >= 3 && length(t.name) <= 125 && can(regex("^[0-9A-Za-z()./_-]+$", t.name)))) &&
      (t.name_prefix == null || (length(t.name_prefix) >= 3 && length(t.name_prefix) <= 99 && can(regex("^[0-9A-Za-z()./_-]+$", t.name_prefix))))
    ])
    error_message = "Launch template name must be 3-125 characters and name_prefix 3-99 characters, using only alphanumerics and ()./_- (provider limits)."
  }

  validation {
    condition     = alltrue([for t in var.launch_templates : length(trimspace(t.image_id)) > 0])
    error_message = "image_id must be a non-empty AMI ID or resolve:ssm reference."
  }

  validation {
    condition     = alltrue([for t in var.launch_templates : t.update_default_version != true || t.default_version == null])
    error_message = "update_default_version conflicts with default_version; set at most one."
  }

  validation {
    condition = alltrue([
      for t in var.launch_templates :
      t.instance_initiated_shutdown_behavior == null || contains(["stop", "terminate"], t.instance_initiated_shutdown_behavior)
    ])
    error_message = "instance_initiated_shutdown_behavior must be stop or terminate."
  }

  validation {
    condition     = alltrue([for t in var.launch_templates : length(t.vpc_security_group_ids) == 0 || length(t.security_group_names) == 0])
    error_message = "vpc_security_group_ids and security_group_names conflict; set at most one."
  }

  validation {
    condition = alltrue([
      for t in var.launch_templates : alltrue([
        for k, b in t.block_device_mappings :
        length(trimspace(k)) > 0 &&
        ((b.ebs != null ? 1 : 0) + (b.no_device != null ? 1 : 0) + (b.virtual_name != null ? 1 : 0)) == 1
      ])
    ])
    error_message = "Each block_device_mappings entry needs a non-empty device name key and exactly one of ebs, no_device or virtual_name."
  }

  validation {
    condition = alltrue([
      for t in var.launch_templates : alltrue([
        for b in values(t.block_device_mappings) :
        b.ebs == null || b.ebs.volume_type == null || contains(["standard", "gp2", "gp3", "io1", "io2", "st1", "sc1"], b.ebs.volume_type)
      ])
    ])
    error_message = "block_device_mappings ebs.volume_type must be one of standard, gp2, gp3, io1, io2, st1 or sc1."
  }

  validation {
    condition = alltrue([
      for t in var.launch_templates : alltrue([
        for b in values(t.block_device_mappings) :
        b.ebs == null || b.ebs.iops == null || b.ebs.volume_type == null || contains(["io1", "io2", "gp3"], b.ebs.volume_type)
      ])
    ])
    error_message = "block_device_mappings ebs.iops is only valid with volume_type io1, io2 or gp3."
  }

  validation {
    condition = alltrue([
      for t in var.launch_templates : alltrue([
        for b in values(t.block_device_mappings) :
        b.ebs == null || b.ebs.throughput == null || b.ebs.volume_type == "gp3"
      ])
    ])
    error_message = "block_device_mappings ebs.throughput is only valid with volume_type gp3."
  }

  validation {
    condition = alltrue([
      for t in var.launch_templates : alltrue([
        for b in values(t.block_device_mappings) :
        b.ebs == null || b.ebs.throughput == null || (b.ebs.throughput >= 125 && b.ebs.throughput <= 2000)
      ])
    ])
    error_message = "block_device_mappings ebs.throughput must be between 125 and 2000 MiB/s."
  }

  validation {
    condition = alltrue([
      for t in var.launch_templates : alltrue([
        for b in values(t.block_device_mappings) :
        b.ebs == null || b.ebs.volume_initialization_rate == null || (b.ebs.volume_initialization_rate >= 100 && b.ebs.volume_initialization_rate <= 300)
      ])
    ])
    error_message = "block_device_mappings ebs.volume_initialization_rate must be between 100 and 300 MiB/s."
  }

  validation {
    condition = alltrue([
      for t in var.launch_templates : t.metadata_options == null || (
        (t.metadata_options.http_endpoint == null || contains(["enabled", "disabled"], t.metadata_options.http_endpoint)) &&
        (t.metadata_options.http_protocol_ipv6 == null || contains(["enabled", "disabled"], t.metadata_options.http_protocol_ipv6)) &&
        (t.metadata_options.http_tokens == null || contains(["optional", "required"], t.metadata_options.http_tokens)) &&
        (t.metadata_options.instance_metadata_tags == null || contains(["enabled", "disabled"], t.metadata_options.instance_metadata_tags)) &&
        (t.metadata_options.http_put_response_hop_limit == null || (t.metadata_options.http_put_response_hop_limit >= 1 && t.metadata_options.http_put_response_hop_limit <= 64))
      )
    ])
    error_message = "metadata_options accepts enabled/disabled endpoints, optional/required http_tokens, enabled/disabled instance_metadata_tags, and a hop limit of 1-64."
  }

  validation {
    condition = alltrue([
      for t in var.launch_templates :
      t.iam_instance_profile == null || (t.iam_instance_profile.name == null) != (t.iam_instance_profile.arn == null)
    ])
    error_message = "iam_instance_profile must set exactly one of name or arn."
  }

  validation {
    condition = alltrue([
      for t in var.launch_templates : t.placement == null || (
        (t.placement.affinity == null || contains(["default", "host"], t.placement.affinity)) &&
        (t.placement.tenancy == null || contains(["default", "dedicated", "host"], t.placement.tenancy)) &&
        (t.placement.group_id == null || t.placement.group_name == null)
      )
    ])
    error_message = "placement affinity must be default or host, tenancy must be default, dedicated or host, and group_id and group_name conflict."
  }

  validation {
    condition = alltrue([
      for t in var.launch_templates : t.cpu_options == null || (
        (t.cpu_options.core_count == null || t.cpu_options.core_count >= 1) &&
        (t.cpu_options.threads_per_core == null || t.cpu_options.threads_per_core >= 1) &&
        (t.cpu_options.amd_sev_snp == null || contains(["enabled", "disabled"], t.cpu_options.amd_sev_snp)) &&
        (t.cpu_options.nested_virtualization == null || contains(["enabled", "disabled"], t.cpu_options.nested_virtualization))
      )
    ])
    error_message = "cpu_options core_count and threads_per_core must be at least 1; amd_sev_snp and nested_virtualization accept enabled or disabled."
  }

  validation {
    condition     = alltrue([for t in var.launch_templates : t.credit_specification == null || t.credit_specification.cpu_credits == null || contains(["standard", "unlimited"], t.credit_specification.cpu_credits)])
    error_message = "credit_specification.cpu_credits must be standard or unlimited."
  }

  validation {
    condition = alltrue([
      for t in var.launch_templates : t.instance_market_options == null || (
        (t.instance_market_options.market_type == null || t.instance_market_options.market_type == "spot") &&
        (t.instance_market_options.spot_options == null || (
          (t.instance_market_options.spot_options.instance_interruption_behavior == null || contains(["hibernate", "stop", "terminate"], t.instance_market_options.spot_options.instance_interruption_behavior)) &&
          (t.instance_market_options.spot_options.spot_instance_type == null || contains(["one-time", "persistent"], t.instance_market_options.spot_options.spot_instance_type)) &&
          (t.instance_market_options.spot_options.block_duration_minutes == null || contains([60, 120, 180, 240, 300, 360], t.instance_market_options.spot_options.block_duration_minutes))
        ))
      )
    ])
    error_message = "instance_market_options market_type must be spot; spot options accept hibernate/stop/terminate interruptions, one-time/persistent requests, and a 60-360 minute block in 60-minute steps."
  }

  validation {
    condition = alltrue([
      for t in var.launch_templates : t.capacity_reservation_specification == null || (
        (t.capacity_reservation_specification.capacity_reservation_preference == null || contains(["capacity-reservations-only", "open", "none"], t.capacity_reservation_specification.capacity_reservation_preference)) &&
        (t.capacity_reservation_specification.capacity_reservation_target == null || (
          (t.capacity_reservation_specification.capacity_reservation_target.capacity_reservation_id == null) !=
          (t.capacity_reservation_specification.capacity_reservation_target.capacity_reservation_resource_group_arn == null)
        )) &&
        (t.capacity_reservation_specification.capacity_reservation_target == null || t.capacity_reservation_specification.capacity_reservation_preference == null || t.capacity_reservation_specification.capacity_reservation_preference == "capacity-reservations-only")
      )
    ])
    error_message = "capacity_reservation_specification accepts capacity-reservations-only/open/none; a target needs exactly one of id or resource group ARN, and a target with a preference requires capacity-reservations-only."
  }

  validation {
    condition     = alltrue([for t in var.launch_templates : t.maintenance_options == null || t.maintenance_options.auto_recovery == null || contains(["default", "disabled"], t.maintenance_options.auto_recovery)])
    error_message = "maintenance_options.auto_recovery must be default or disabled."
  }

  validation {
    condition     = alltrue([for t in var.launch_templates : t.private_dns_name_options == null || t.private_dns_name_options.hostname_type == null || contains(["ip-name", "resource-name"], t.private_dns_name_options.hostname_type)])
    error_message = "private_dns_name_options.hostname_type must be ip-name or resource-name."
  }

  validation {
    condition     = alltrue([for t in var.launch_templates : t.network_performance_options == null || t.network_performance_options.bandwidth_weighting == null || contains(["default", "vpc-1", "ebs-1"], t.network_performance_options.bandwidth_weighting)])
    error_message = "network_performance_options.bandwidth_weighting must be default, vpc-1 or ebs-1."
  }

  validation {
    condition = alltrue([
      for t in var.launch_templates : alltrue([
        for k, s in t.tag_specifications :
        length(trimspace(k)) > 0 && contains(["instance", "volume", "network-interface", "spot-instances-request"], s.resource_type)
      ])
    ])
    error_message = "tag_specifications needs non-empty keys and resource_type instance, volume, network-interface or spot-instances-request."
  }
}
