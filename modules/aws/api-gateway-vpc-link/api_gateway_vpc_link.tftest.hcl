mock_provider "aws" {}

run "empty" {
  command = plan

  variables {
    vpc_links = {}
  }

  assert {
    condition     = length(output.vpc_link_ids) == 0 && length(output.vpc_link_arns) == 0 && length(output.vpc_link_names) == 0
    error_message = "an empty input must plan no VPC links"
  }
}

run "valid_both_families" {
  command = plan

  variables {
    vpc_links = {
      "rest-api" = {
        name        = "example-rest"
        type        = "REST"
        description = "Private integration for the REST API"
        target_arns = ["arn:aws:elasticloadbalancing:eu-west-1:123456789012:loadbalancer/net/example/0123456789abcdef"]
        tags        = { Environment = "test" }
      }

      "http-api" = {
        name               = "example-http"
        type               = "HTTP"
        subnet_ids         = ["subnet-0123456789abcdef0", "subnet-0fedcba9876543210"]
        security_group_ids = ["sg-0123456789abcdef0"]
        tags               = { Environment = "test" }
      }
    }
  }

  assert {
    condition     = length(aws_api_gateway_vpc_link.rest) == 1 && length(aws_apigatewayv2_vpc_link.http) == 1
    error_message = "each entry must plan the resource matching its type"
  }

  assert {
    condition     = aws_api_gateway_vpc_link.rest["rest-api"].target_arns[0] == "arn:aws:elasticloadbalancing:eu-west-1:123456789012:loadbalancer/net/example/0123456789abcdef"
    error_message = "the NLB target ARN must pass through to the REST link"
  }

  assert {
    condition     = aws_api_gateway_vpc_link.rest["rest-api"].description == "Private integration for the REST API"
    error_message = "the description must pass through to the REST link"
  }

  assert {
    condition     = length(aws_apigatewayv2_vpc_link.http["http-api"].subnet_ids) == 2 && contains(aws_apigatewayv2_vpc_link.http["http-api"].security_group_ids, "sg-0123456789abcdef0")
    error_message = "subnets and security groups must pass through to the HTTP link"
  }

  assert {
    condition     = length(aws_api_gateway_vpc_link.rest["rest-api"].tags) == 2 && length(aws_apigatewayv2_vpc_link.http["http-api"].tags) == 2
    error_message = "tags must include the caller tags plus the Name tag"
  }

  assert {
    condition     = length(output.vpc_link_ids) == 2 && length(output.vpc_link_arns) == 2 && length(output.vpc_link_names) == 2
    error_message = "outputs must merge both link families keyed identically to the input"
  }
}

run "reject_unknown_type" {
  command = plan

  variables {
    vpc_links = {
      "bad" = {
        name = "example"
        type = "VPCLINK"
      }
    }
  }

  expect_failures = [var.vpc_links]
}

run "reject_blank_name" {
  command = plan

  variables {
    vpc_links = {
      "bad" = {
        name        = " "
        type        = "REST"
        target_arns = ["arn:aws:elasticloadbalancing:eu-west-1:123456789012:loadbalancer/net/example/0123456789abcdef"]
      }
    }
  }

  expect_failures = [var.vpc_links]
}

run "reject_http_name_too_long" {
  command = plan

  variables {
    vpc_links = {
      "bad" = {
        name               = join("", [for i in range(13) : "0123456789"])
        type               = "HTTP"
        subnet_ids         = ["subnet-0123456789abcdef0"]
        security_group_ids = ["sg-0123456789abcdef0"]
      }
    }
  }

  expect_failures = [var.vpc_links]
}

run "reject_rest_without_target" {
  command = plan

  variables {
    vpc_links = {
      "bad" = {
        name = "example-rest"
        type = "REST"
      }
    }
  }

  expect_failures = [var.vpc_links]
}

run "reject_rest_with_multiple_targets" {
  command = plan

  variables {
    vpc_links = {
      "bad" = {
        name = "example-rest"
        type = "REST"
        target_arns = [
          "arn:aws:elasticloadbalancing:eu-west-1:123456789012:loadbalancer/net/one/0123456789abcdef",
          "arn:aws:elasticloadbalancing:eu-west-1:123456789012:loadbalancer/net/two/0123456789abcdef",
        ]
      }
    }
  }

  expect_failures = [var.vpc_links]
}

run "reject_rest_with_subnets" {
  command = plan

  variables {
    vpc_links = {
      "bad" = {
        name        = "example-rest"
        type        = "REST"
        target_arns = ["arn:aws:elasticloadbalancing:eu-west-1:123456789012:loadbalancer/net/example/0123456789abcdef"]
        subnet_ids  = ["subnet-0123456789abcdef0"]
      }
    }
  }

  expect_failures = [var.vpc_links]
}

run "reject_http_without_subnets" {
  command = plan

  variables {
    vpc_links = {
      "bad" = {
        name               = "example-http"
        type               = "HTTP"
        security_group_ids = ["sg-0123456789abcdef0"]
      }
    }
  }

  expect_failures = [var.vpc_links]
}

run "reject_http_without_security_groups" {
  command = plan

  variables {
    vpc_links = {
      "bad" = {
        name       = "example-http"
        type       = "HTTP"
        subnet_ids = ["subnet-0123456789abcdef0"]
      }
    }
  }

  expect_failures = [var.vpc_links]
}

run "reject_http_with_rest_fields" {
  command = plan

  variables {
    vpc_links = {
      "bad" = {
        name               = "example-http"
        type               = "HTTP"
        description        = "REST only"
        subnet_ids         = ["subnet-0123456789abcdef0"]
        security_group_ids = ["sg-0123456789abcdef0"]
      }
    }
  }

  expect_failures = [var.vpc_links]
}

run "reject_blank_target_arn" {
  command = plan

  variables {
    vpc_links = {
      "bad" = {
        name        = "example-rest"
        type        = "REST"
        target_arns = [" "]
      }
    }
  }

  expect_failures = [var.vpc_links]
}

run "reject_rest_with_security_groups" {
  command = plan

  variables {
    vpc_links = {
      "bad" = {
        name               = "example-rest"
        type               = "REST"
        target_arns        = ["arn:aws:elasticloadbalancing:eu-west-1:123456789012:loadbalancer/net/example/0123456789abcdef"]
        security_group_ids = ["sg-0123456789abcdef0"]
      }
    }
  }

  expect_failures = [var.vpc_links]
}

run "reject_http_with_targets" {
  command = plan

  variables {
    vpc_links = {
      "bad" = {
        name               = "example-http"
        type               = "HTTP"
        target_arns        = ["arn:aws:elasticloadbalancing:eu-west-1:123456789012:loadbalancer/net/example/0123456789abcdef"]
        subnet_ids         = ["subnet-0123456789abcdef0"]
        security_group_ids = ["sg-0123456789abcdef0"]
      }
    }
  }

  expect_failures = [var.vpc_links]
}
