mock_provider "akamai" {
  mock_resource "akamai_cps_dv_validation" {
    defaults = {
      id = "12345"
    }
  }
}

run "wiring" {
  command = plan

  variables {
    validations = {
      "web" = {
        enrollment_id                          = 12345
        acknowledge_post_verification_warnings = true
      }
      "api" = {
        enrollment_id = 67890
        sans          = ["api.example.com"]
      }
    }
  }

  assert {
    condition     = length(output.statuses) == 2
    error_message = "both validations created, keyed by map key"
  }

  assert {
    condition     = akamai_cps_dv_validation.validation["web"].enrollment_id == 12345
    error_message = "enrollment_id passes through"
  }

  assert {
    condition     = length(akamai_cps_dv_validation.validation["api"].sans) == 1
    error_message = "sans pass through"
  }
}

run "rejects_bad_enrollment_id" {
  command = plan

  variables {
    validations = {
      "bad" = {
        enrollment_id = 0
      }
    }
  }

  expect_failures = [var.validations]
}
