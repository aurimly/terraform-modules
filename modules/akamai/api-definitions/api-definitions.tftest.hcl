mock_provider "akamai" {
  mock_resource "akamai_apidefinitions_api" {
    defaults = {
      id                 = 123
      latest_version     = 1
      staging_version    = 1
      production_version = 1
    }
  }
  mock_resource "akamai_apidefinitions_resource_operations" {
    defaults = {
      version = 2
    }
  }
  mock_resource "akamai_apidefinitions_activation" {
    defaults = {
      status = "ACTIVE"
    }
  }
}

run "wiring" {
  command = plan

  variables {
    apis = {
      example = {
        contract_id = "1-AB12"
        group_id    = 12345
        api         = jsonencode({ name = "example-api", hostnames = ["example.com"] })
      }
    }

    resource_operations = {
      example = {
        api_key             = "example"
        resource_operations = jsonencode({ operations = { "/example" = { getExample = { method = "GET", purpose = "login" } } } })
      }
    }

    activations = {
      staging = {
        api_key = "example"
        network = "STAGING"
      }
    }
  }

  assert {
    condition     = length(akamai_apidefinitions_api.api) == 1
    error_message = "expected one API"
  }

  assert {
    condition     = length(akamai_apidefinitions_resource_operations.operations) == 1
    error_message = "expected one resource-operation set"
  }

  assert {
    condition     = length(akamai_apidefinitions_activation.activation) == 1
    error_message = "expected one activation"
  }

  assert {
    condition     = contains(keys(output.activation_statuses), "staging")
    error_message = "activation_statuses must be keyed like the input activations"
  }
}

run "raw_api_id" {
  command = plan

  variables {
    resource_operations = {
      raw = {
        api_id              = 321
        resource_operations = jsonencode({ operations = {} })
      }
    }

    activations = {
      production = {
        api_id  = 321
        version = 7
        network = "PRODUCTION"
      }
    }
  }

  assert {
    condition     = akamai_apidefinitions_activation.activation["production"].version == 7
    error_message = "a raw-api_id activation must keep its pinned version"
  }
}

run "rejects_invalid_api_json" {
  command = plan

  variables {
    apis = {
      bad = {
        contract_id = "1-AB12"
        group_id    = 12345
        api         = "[1, 2, 3]"
      }
    }
  }

  expect_failures = [var.apis]
}

run "rejects_operations_without_operations_key" {
  command = plan

  variables {
    resource_operations = {
      bad = {
        api_id              = 123
        resource_operations = jsonencode({ resources = {} })
      }
    }
  }

  expect_failures = [var.resource_operations]
}

run "rejects_both_api_references" {
  command = plan

  variables {
    apis = {
      example = {
        contract_id = "1-AB12"
        group_id    = 12345
        api         = jsonencode({ name = "example-api", hostnames = ["example.com"] })
      }
    }

    activations = {
      bad = {
        api_key = "example"
        api_id  = 123
        network = "STAGING"
      }
    }
  }

  expect_failures = [var.activations]
}

run "rejects_raw_api_id_without_version" {
  command = plan

  variables {
    activations = {
      bad = {
        api_id  = 123
        network = "STAGING"
      }
    }
  }

  expect_failures = [var.activations]
}

run "rejects_unknown_network" {
  command = plan

  variables {
    activations = {
      bad = {
        api_id  = 123
        version = 1
        network = "staging"
      }
    }
  }

  expect_failures = [var.activations]
}

run "rejects_ctr_prefix" {
  command = plan

  variables {
    apis = {
      bad = {
        contract_id = "ctr_1-AB12"
        group_id    = 12345
        api         = jsonencode({ name = "example-api", hostnames = ["example.com"] })
      }
    }
  }

  expect_failures = [var.apis]
}

run "rejects_long_notes" {
  command = plan

  variables {
    activations = {
      bad = {
        api_id  = 123
        version = 1
        network = "STAGING"
        notes   = join("", [for _ in range(1001) : "x"])
      }
    }
  }

  expect_failures = [var.activations]
}
