mock_provider "github" {
  mock_resource "github_organization_custom_properties" {
    defaults = {
      id = "environment"
    }
  }

  mock_resource "github_repository_custom_property" {
    defaults = {
      id = "example-org:example-repo:environment"
    }
  }
}

run "custom_properties" {
  command = plan

  variables {
    properties = {
      "environment" = {
        value_type     = "single_select"
        required       = true
        allowed_values = ["development", "staging", "production"]
        default_value  = "development"
      }
      "owner" = {
        value_type = "string"
      }
    }

    repository_properties = {
      "example-repo:environment" = {
        repository     = "example-repo"
        property_name  = "environment"
        property_value = ["production"]
      }
      "example-repo:labels" = {
        repository     = "example-repo"
        property_name  = "labels"
        property_type  = "multi_select"
        property_value = ["one", "two"]
      }
      "example-repo:owner" = {
        repository     = "example-repo"
        property_name  = "owner"
        property_value = ["platform-team"]
      }
    }
  }

  assert {
    condition     = length(github_organization_custom_properties.property) == 2
    error_message = "two property definitions expected"
  }

  assert {
    condition     = length(github_repository_custom_property.value) == 3
    error_message = "three repository property values expected"
  }

  assert {
    condition     = output.property_names["environment"] == "environment"
    error_message = "property names keyed by definition key"
  }
}

run "value_outside_allowed_values" {
  command = plan

  variables {
    properties = {
      "environment" = {
        value_type     = "single_select"
        allowed_values = ["development", "production"]
      }
    }

    repository_properties = {
      "example-repo:environment" = {
        repository     = "example-repo"
        property_name  = "environment"
        property_value = ["staging"]
      }
    }
  }

  expect_failures = [var.repository_properties]
}

run "scalar_property_with_two_values" {
  command = plan

  variables {
    properties = {
      "owner" = {
        value_type = "string"
      }
    }

    repository_properties = {
      "example-repo:owner" = {
        repository     = "example-repo"
        property_name  = "owner"
        property_value = ["platform-team", "infra-team"]
      }
    }
  }

  expect_failures = [var.repository_properties]
}
