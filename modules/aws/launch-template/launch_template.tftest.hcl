mock_provider "aws" {}

run "empty" {
  command = plan

  variables {
    launch_templates = {}
  }

  assert {
    condition     = length(output.launch_template_ids) == 0
    error_message = "an empty input must plan no launch templates"
  }

  assert {
    condition     = length(output.launch_template_names) == 0
    error_message = "an empty input must produce empty name outputs"
  }
}

run "valid_launch_template" {
  command = plan

  variables {
    launch_templates = {
      "web" = {
        name          = "example-web"
        image_id      = "ami-0123456789abcdef0"
        instance_type = "t3.micro"
        key_name      = "example-key"

        vpc_security_group_ids = ["sg-0123456789abcdef0"]
        user_data              = "#!/bin/bash\necho hello\n"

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
        }

        tags = { Environment = "test" }
      }
    }
  }

  assert {
    condition     = length(output.launch_template_ids) == 1
    error_message = "one input entry must plan one launch template"
  }

  assert {
    condition     = aws_launch_template.launch_template["web"].user_data == base64encode("#!/bin/bash\necho hello\n")
    error_message = "user_data must be base64-encoded by the module"
  }

  assert {
    condition     = aws_launch_template.launch_template["web"].instance_type == "t3.micro"
    error_message = "instance_type must pass through to the launch template"
  }

  assert {
    condition     = aws_launch_template.launch_template["web"].tags["Environment"] == "test" && aws_launch_template.launch_template["web"].tags["Name"] == "example-web"
    error_message = "tags must merge the Name tag when name is set"
  }

  assert {
    condition     = aws_launch_template.launch_template["web"].block_device_mappings[0].device_name == "/dev/xvda"
    error_message = "the block device map key must become device_name"
  }
}

run "valid_full_launch_template" {
  command = plan

  variables {
    launch_templates = {
      "full" = {
        name        = "example-full"
        description = "full option coverage"
        image_id    = "ami-0123456789abcdef0"

        instance_type = "m6i.large"
        key_name      = "example-key"
        kernel_id     = "aki-0123456789abcdef0"
        ram_disk_id   = "ari-0123456789abcdef0"

        vpc_security_group_ids               = ["sg-0123456789abcdef0"]
        ebs_optimized                        = true
        disable_api_termination              = false
        disable_api_stop                     = false
        instance_initiated_shutdown_behavior = "terminate"
        default_version                      = 1

        metadata_options = {
          http_endpoint               = "enabled"
          http_protocol_ipv6          = "disabled"
          http_put_response_hop_limit = 2
          http_tokens                 = "required"
          instance_metadata_tags      = "enabled"
        }

        placement = {
          availability_zone = "eu-west-1a"
          tenancy           = "default"
        }

        cpu_options = {
          core_count            = 2
          threads_per_core      = 1
          amd_sev_snp           = "disabled"
          nested_virtualization = "disabled"
        }

        credit_specification = {
          cpu_credits = "standard"
        }

        monitoring = {
          enabled = true
        }

        instance_market_options = {
          market_type = "spot"
          spot_options = {
            instance_interruption_behavior = "terminate"
            spot_instance_type             = "one-time"
          }
        }

        capacity_reservation_specification = {
          capacity_reservation_preference = "open"
        }

        hibernation_options = {
          configured = false
        }

        enclave_options = {
          enabled = false
        }

        maintenance_options = {
          auto_recovery = "default"
        }

        private_dns_name_options = {
          enable_resource_name_dns_a_record = true
          hostname_type                     = "ip-name"
        }

        network_performance_options = {
          bandwidth_weighting = "default"
        }

        tags = { Environment = "test" }
      }
    }
  }

  assert {
    condition     = aws_launch_template.launch_template["full"].monitoring[0].enabled == true
    error_message = "monitoring must pass through"
  }

  assert {
    condition     = aws_launch_template.launch_template["full"].credit_specification[0].cpu_credits == "standard"
    error_message = "credit_specification must pass through"
  }

  assert {
    condition     = aws_launch_template.launch_template["full"].placement[0].tenancy == "default"
    error_message = "placement must pass through"
  }

  assert {
    condition     = aws_launch_template.launch_template["full"].private_dns_name_options[0].hostname_type == "ip-name"
    error_message = "private DNS name options must pass through"
  }
}

run "name_and_prefix_both_fail" {
  command = plan

  variables {
    launch_templates = {
      "bad" = {
        name        = "example-web"
        name_prefix = "example-"
        image_id    = "ami-0123456789abcdef0"
      }
    }
  }

  expect_failures = [var.launch_templates]
}

run "name_and_prefix_neither_fail" {
  command = plan

  variables {
    launch_templates = {
      "bad" = {
        image_id = "ami-0123456789abcdef0"
      }
    }
  }

  expect_failures = [var.launch_templates]
}

run "name_charset_fail" {
  command = plan

  variables {
    launch_templates = {
      "bad" = {
        name     = "example web"
        image_id = "ami-0123456789abcdef0"
      }
    }
  }

  expect_failures = [var.launch_templates]
}

run "name_too_short_fail" {
  command = plan

  variables {
    launch_templates = {
      "bad" = {
        name     = "ab"
        image_id = "ami-0123456789abcdef0"
      }
    }
  }

  expect_failures = [var.launch_templates]
}

run "name_too_long_fail" {
  command = plan

  variables {
    launch_templates = {
      "bad" = {
        name     = join("", [for i in range(126) : "a"])
        image_id = "ami-0123456789abcdef0"
      }
    }
  }

  expect_failures = [var.launch_templates]
}

run "name_prefix_too_short_fail" {
  command = plan

  variables {
    launch_templates = {
      "bad" = {
        name_prefix = "ab"
        image_id    = "ami-0123456789abcdef0"
      }
    }
  }

  expect_failures = [var.launch_templates]
}

run "name_prefix_too_long_fail" {
  command = plan

  variables {
    launch_templates = {
      "bad" = {
        name_prefix = join("", [for i in range(100) : "a"])
        image_id    = "ami-0123456789abcdef0"
      }
    }
  }

  expect_failures = [var.launch_templates]
}

run "empty_image_fail" {
  command = plan

  variables {
    launch_templates = {
      "bad" = {
        name     = "example-web"
        image_id = " "
      }
    }
  }

  expect_failures = [var.launch_templates]
}

run "default_version_conflict_fail" {
  command = plan

  variables {
    launch_templates = {
      "bad" = {
        name                   = "example-web"
        image_id               = "ami-0123456789abcdef0"
        default_version        = 2
        update_default_version = true
      }
    }
  }

  expect_failures = [var.launch_templates]
}

run "iam_profile_both_fail" {
  command = plan

  variables {
    launch_templates = {
      "bad" = {
        name     = "example-web"
        image_id = "ami-0123456789abcdef0"
        iam_instance_profile = {
          name = "example-ec2-profile"
          arn  = "arn:aws:iam::123456789012:instance-profile/example-ec2-profile"
        }
      }
    }
  }

  expect_failures = [var.launch_templates]
}

run "iam_profile_neither_fail" {
  command = plan

  variables {
    launch_templates = {
      "bad" = {
        name                 = "example-web"
        image_id             = "ami-0123456789abcdef0"
        iam_instance_profile = {}
      }
    }
  }

  expect_failures = [var.launch_templates]
}

run "block_device_multiple_types_fail" {
  command = plan

  variables {
    launch_templates = {
      "bad" = {
        name     = "example-web"
        image_id = "ami-0123456789abcdef0"
        block_device_mappings = {
          "/dev/xvda" = {
            no_device = ""
            ebs = {
              volume_size = 20
            }
          }
        }
      }
    }
  }

  expect_failures = [var.launch_templates]
}

run "block_device_volume_type_fail" {
  command = plan

  variables {
    launch_templates = {
      "bad" = {
        name     = "example-web"
        image_id = "ami-0123456789abcdef0"
        block_device_mappings = {
          "/dev/xvda" = {
            ebs = {
              volume_type = "gp4"
            }
          }
        }
      }
    }
  }

  expect_failures = [var.launch_templates]
}

run "security_group_conflict_fail" {
  command = plan

  variables {
    launch_templates = {
      "bad" = {
        name                   = "example-web"
        image_id               = "ami-0123456789abcdef0"
        vpc_security_group_ids = ["sg-0123456789abcdef0"]
        security_group_names   = ["example-sg"]
      }
    }
  }

  expect_failures = [var.launch_templates]
}

run "metadata_enum_fail" {
  command = plan

  variables {
    launch_templates = {
      "bad" = {
        name     = "example-web"
        image_id = "ami-0123456789abcdef0"
        metadata_options = {
          http_tokens = "optional-v2"
        }
      }
    }
  }

  expect_failures = [var.launch_templates]
}

run "spot_instance_type_fail" {
  command = plan

  variables {
    launch_templates = {
      "bad" = {
        name     = "example-web"
        image_id = "ami-0123456789abcdef0"
        instance_market_options = {
          market_type = "spot"
          spot_options = {
            spot_instance_type = "scheduled"
          }
        }
      }
    }
  }

  expect_failures = [var.launch_templates]
}

run "capacity_target_both_fail" {
  command = plan

  variables {
    launch_templates = {
      "bad" = {
        name     = "example-web"
        image_id = "ami-0123456789abcdef0"
        capacity_reservation_specification = {
          capacity_reservation_preference = "capacity-reservations-only"
          capacity_reservation_target = {
            capacity_reservation_id                 = "cr-0123456789abcdef0"
            capacity_reservation_resource_group_arn = "arn:aws:resource-groups:eu-west-1:123456789012:group/example"
          }
        }
      }
    }
  }

  expect_failures = [var.launch_templates]
}

run "tag_specification_type_fail" {
  command = plan

  variables {
    launch_templates = {
      "bad" = {
        name     = "example-web"
        image_id = "ami-0123456789abcdef0"
        tag_specifications = {
          "bad" = {
            resource_type = "elastic-gpu"
            tags          = { Role = "web" }
          }
        }
      }
    }
  }

  expect_failures = [var.launch_templates]
}
