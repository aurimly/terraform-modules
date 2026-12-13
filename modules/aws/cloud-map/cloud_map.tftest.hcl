mock_provider "aws" {}

run "empty" {
  command = plan

  variables {
    namespaces = {}
    services   = {}
  }

  assert {
    condition     = length(output.namespace_ids) == 0 && length(output.namespace_arns) == 0 && length(output.hosted_zone_ids) == 0
    error_message = "an empty input must plan no namespaces"
  }

  assert {
    condition     = length(output.service_ids) == 0 && length(output.service_arns) == 0
    error_message = "an empty input must produce empty service outputs"
  }
}

run "valid_all_namespace_types" {
  command = plan

  variables {
    namespaces = {
      "private" = {
        name   = "example.internal"
        type   = "PRIVATE_DNS"
        vpc_id = "vpc-0123456789abcdef0"
      }
      "public" = {
        name = "example.example.com"
        type = "PUBLIC_DNS"
      }
      "http" = {
        name        = "example-connect"
        type        = "HTTP"
        description = "Service Connect namespace"
      }
    }
    services = {}
  }

  assert {
    condition     = length(aws_service_discovery_private_dns_namespace.namespace) == 1 && length(aws_service_discovery_public_dns_namespace.namespace) == 1 && length(aws_service_discovery_http_namespace.namespace) == 1
    error_message = "each namespace type must plan its own resource"
  }

  assert {
    condition     = aws_service_discovery_private_dns_namespace.namespace["private"].vpc == "vpc-0123456789abcdef0"
    error_message = "the VPC must pass through to the private namespace"
  }

  assert {
    condition     = aws_service_discovery_http_namespace.namespace["http"].description == "Service Connect namespace"
    error_message = "the description must pass through to the HTTP namespace"
  }
}

run "valid_dns_service_from_key" {
  command = plan

  variables {
    namespaces = {
      "internal" = {
        name   = "example.internal"
        type   = "PRIVATE_DNS"
        vpc_id = "vpc-0123456789abcdef0"
      }
    }
    services = {
      "api" = {
        name          = "api"
        namespace_key = "internal"

        dns_config = {
          dns_records = {
            "a"    = { ttl = 10, type = "A" }
            "aaaa" = { ttl = 30, type = "AAAA" }
          }
        }

        tags = { Environment = "test" }
      }
    }
  }

  assert {
    condition     = length(aws_service_discovery_service.service) == 1
    error_message = "one service entry must plan one Cloud Map service"
  }

  assert {
    condition     = length(aws_service_discovery_service.service["api"].dns_config) == 1 && aws_service_discovery_service.service["api"].dns_config[0].routing_policy == "MULTIVALUE"
    error_message = "the DNS config must carry the default routing policy"
  }

  assert {
    condition     = length(aws_service_discovery_service.service["api"].dns_config[0].dns_records) == 2
    error_message = "every dns_records entry must be planned"
  }

  assert {
    condition     = length(aws_service_discovery_service.service["api"].tags) == 2
    error_message = "tags must include the caller tags plus the Name tag"
  }
}

run "valid_http_service_from_key" {
  command = plan

  variables {
    namespaces = {
      "connect" = {
        name = "example-connect"
        type = "HTTP"
      }
    }
    services = {
      "api" = {
        name          = "api-connect"
        namespace_key = "connect"
      }
    }
  }

  assert {
    condition     = aws_service_discovery_service.service["api"].type == "HTTP"
    error_message = "HTTP namespace services must set type = HTTP"
  }

  assert {
    condition     = length(aws_service_discovery_service.service["api"].dns_config) == 0
    error_message = "HTTP namespace services must not carry a DNS config"
  }

  assert {
    condition     = aws_service_discovery_service.service["api"].namespace_id != null
    error_message = "HTTP namespace services must set the top-level namespace_id"
  }
}

run "valid_weighted_cname_from_literal_id" {
  command = plan

  variables {
    services = {
      "canary" = {
        name         = "canary"
        namespace_id = "ns-0123456789abcdef0"

        dns_config = {
          routing_policy = "WEIGHTED"
          dns_records = {
            "cname" = { ttl = 60, type = "CNAME" }
          }
        }
      }
    }
  }

  assert {
    condition     = aws_service_discovery_service.service["canary"].dns_config[0].namespace_id == "ns-0123456789abcdef0"
    error_message = "a literal namespace ID must resolve into dns_config"
  }

  assert {
    condition     = aws_service_discovery_service.service["canary"].dns_config[0].routing_policy == "WEIGHTED"
    error_message = "the routing policy must pass through"
  }
}

run "reject_unknown_namespace_type" {
  command = plan

  variables {
    namespaces = {
      "bad" = {
        name = "example.internal"
        type = "INTERNAL"
      }
    }
  }

  expect_failures = [var.namespaces]
}

run "reject_private_namespace_without_vpc" {
  command = plan

  variables {
    namespaces = {
      "bad" = {
        name = "example.internal"
        type = "PRIVATE_DNS"
      }
    }
  }

  expect_failures = [var.namespaces]
}

run "reject_vpc_on_public_namespace" {
  command = plan

  variables {
    namespaces = {
      "bad" = {
        name   = "example.example.com"
        type   = "PUBLIC_DNS"
        vpc_id = "vpc-0123456789abcdef0"
      }
    }
  }

  expect_failures = [var.namespaces]
}

run "reject_both_namespace_references" {
  command = plan

  variables {
    services = {
      "bad" = {
        name          = "api"
        namespace_key = "internal"
        namespace_id  = "ns-0123456789abcdef0"
      }
    }
  }

  expect_failures = [var.services]
}

run "reject_unknown_namespace_key" {
  command = plan

  variables {
    services = {
      "bad" = {
        name          = "api"
        namespace_key = "missing"
      }
    }
  }

  expect_failures = [var.services]
}

run "reject_malformed_namespace_id" {
  command = plan

  variables {
    services = {
      "bad" = {
        name         = "api"
        namespace_id = "0123456789"
      }
    }
  }

  expect_failures = [var.services]
}

run "reject_empty_dns_records" {
  command = plan

  variables {
    services = {
      "bad" = {
        name         = "api"
        namespace_id = "ns-0123456789abcdef0"
        dns_config   = { dns_records = {} }
      }
    }
  }

  expect_failures = [var.services]
}

run "reject_bad_record_type" {
  command = plan

  variables {
    services = {
      "bad" = {
        name         = "api"
        namespace_id = "ns-0123456789abcdef0"
        dns_config = {
          dns_records = {
            "mx" = { ttl = 10, type = "MX" }
          }
        }
      }
    }
  }

  expect_failures = [var.services]
}

run "reject_mixed_record_types" {
  command = plan

  variables {
    services = {
      "bad" = {
        name         = "api"
        namespace_id = "ns-0123456789abcdef0"
        dns_config = {
          dns_records = {
            "a"   = { ttl = 10, type = "A" }
            "srv" = { ttl = 10, type = "SRV" }
          }
        }
      }
    }
  }

  expect_failures = [var.services]
}

run "reject_negative_fractional_ttl" {
  command = plan

  variables {
    services = {
      "bad" = {
        name         = "api"
        namespace_id = "ns-0123456789abcdef0"
        dns_config = {
          dns_records = {
            "a" = { ttl = -1, type = "A" }
            "b" = { ttl = 1.5, type = "A" }
          }
        }
      }
    }
  }

  expect_failures = [var.services]
}

run "reject_bad_routing_policy" {
  command = plan

  variables {
    services = {
      "bad" = {
        name         = "api"
        namespace_id = "ns-0123456789abcdef0"
        dns_config = {
          routing_policy = "FAILOVER"
          dns_records = {
            "a" = { ttl = 10, type = "A" }
          }
        }
      }
    }
  }

  expect_failures = [var.services]
}

run "reject_cname_with_multivalue" {
  command = plan

  variables {
    services = {
      "bad" = {
        name         = "api"
        namespace_id = "ns-0123456789abcdef0"
        dns_config = {
          dns_records = {
            "cname" = { ttl = 60, type = "CNAME" }
          }
        }
      }
    }
  }

  expect_failures = [var.services]
}

run "reject_dns_config_on_http_namespace" {
  command = plan

  variables {
    namespaces = {
      "connect" = {
        name = "example-connect"
        type = "HTTP"
      }
    }
    services = {
      "bad" = {
        name          = "api"
        namespace_key = "connect"
        dns_config = {
          dns_records = {
            "a" = { ttl = 10, type = "A" }
          }
        }
      }
    }
  }

  expect_failures = [var.services]
}

run "reject_dns_namespace_without_dns_config" {
  command = plan

  variables {
    namespaces = {
      "internal" = {
        name   = "example.internal"
        type   = "PRIVATE_DNS"
        vpc_id = "vpc-0123456789abcdef0"
      }
    }
    services = {
      "bad" = {
        name          = "api"
        namespace_key = "internal"
      }
    }
  }

  expect_failures = [var.services]
}

run "valid_dual_stack_from_arn" {
  command = plan

  variables {
    services = {
      "api" = {
        name         = "api"
        namespace_id = "arn:aws:servicediscovery:eu-west-1:123456789012:namespace/ns-0123456789abcdef0"

        dns_config = {
          dns_records = {
            "a"    = { ttl = 10, type = "A" }
            "aaaa" = { ttl = 10, type = "AAAA" }
          }
        }
      }
    }
  }

  assert {
    condition     = aws_service_discovery_service.service["api"].dns_config[0].namespace_id == "ns-0123456789abcdef0"
    error_message = "a namespace ARN must be reduced to its namespace ID"
  }

  assert {
    condition     = length(aws_service_discovery_service.service["api"].dns_config[0].dns_records) == 2
    error_message = "the A/AAAA dual-stack pair must plan both records"
  }
}

run "valid_literal_http_id" {
  command = plan

  variables {
    services = {
      "api" = {
        name         = "api-connect"
        namespace_id = "ns-0123456789abcdef0"
      }
    }
  }

  assert {
    condition     = aws_service_discovery_service.service["api"].type == "HTTP"
    error_message = "a service without dns_config must set type = HTTP"
  }

  assert {
    condition     = length(aws_service_discovery_service.service["api"].dns_config) == 0
    error_message = "a service without dns_config must plan no DNS configuration"
  }
}

run "valid_srv_service" {
  command = plan

  variables {
    services = {
      "api" = {
        name         = "api"
        namespace_id = "ns-0123456789abcdef0"

        dns_config = {
          routing_policy = "WEIGHTED"
          dns_records = {
            "srv" = { ttl = 60, type = "SRV" }
          }
        }
      }
    }
  }

  assert {
    condition     = length(aws_service_discovery_service.service["api"].dns_config[0].dns_records) == 1 && aws_service_discovery_service.service["api"].dns_config[0].dns_records[0].type == "SRV"
    error_message = "an SRV-only service must plan one record"
  }
}

run "reject_blank_namespace_name" {
  command = plan

  variables {
    namespaces = {
      "bad" = {
        name = " "
        type = "HTTP"
      }
    }
  }

  expect_failures = [var.namespaces]
}

run "reject_blank_service_name" {
  command = plan

  variables {
    services = {
      "bad" = {
        name         = " "
        namespace_id = "ns-0123456789abcdef0"
      }
    }
  }

  expect_failures = [var.services]
}

run "reject_zero_namespace_references" {
  command = plan

  variables {
    services = {
      "bad" = {
        name = "api"
        dns_config = {
          dns_records = {
            "a" = { ttl = 10, type = "A" }
          }
        }
      }
    }
  }

  expect_failures = [var.services]
}

run "reject_duplicate_record_type" {
  command = plan

  variables {
    services = {
      "bad" = {
        name         = "api"
        namespace_id = "ns-0123456789abcdef0"

        dns_config = {
          dns_records = {
            "a1" = { ttl = 10, type = "A" }
            "a2" = { ttl = 20, type = "A" }
          }
        }
      }
    }
  }

  expect_failures = [var.services]
}

run "reject_ttl_above_ceiling" {
  command = plan

  variables {
    services = {
      "bad" = {
        name         = "api"
        namespace_id = "ns-0123456789abcdef0"

        dns_config = {
          dns_records = {
            "a" = { ttl = 2147483648, type = "A" }
          }
        }
      }
    }
  }

  expect_failures = [var.services]
}

run "reject_srv_with_a" {
  command = plan

  variables {
    services = {
      "bad" = {
        name         = "api"
        namespace_id = "ns-0123456789abcdef0"

        dns_config = {
          dns_records = {
            "a"   = { ttl = 10, type = "A" }
            "srv" = { ttl = 10, type = "SRV" }
          }
        }
      }
    }
  }

  expect_failures = [var.services]
}

run "reject_malformed_namespace_arn" {
  command = plan

  variables {
    services = {
      "bad" = {
        name         = "api"
        namespace_id = "arn:aws:servicediscovery:eu-west-1:123456789012:service/srv-0123456789abcdef0"
      }
    }
  }

  expect_failures = [var.services]
}

run "reject_cname_with_a" {
  command = plan

  variables {
    services = {
      "bad" = {
        name         = "api"
        namespace_id = "ns-0123456789abcdef0"

        dns_config = {
          routing_policy = "WEIGHTED"
          dns_records = {
            "cname" = { ttl = 60, type = "CNAME" }
            "a"     = { ttl = 60, type = "A" }
          }
        }
      }
    }
  }

  expect_failures = [var.services]
}
