mock_provider "akamai" {
  mock_resource "akamai_cps_third_party_enrollment" {
    defaults = {
      id = "12345"
    }
  }
}

run "wiring" {
  command = plan

  variables {
    enrollments = {
      "web" = {
        common_name           = "www.example.com"
        secure_network        = "enhanced-tls"
        sni_only              = true
        contract_id           = "ctr_C-0N7RAC7"
        change_management     = true
        exclude_sans          = true
        auto_approve_warnings = ["CERTIFICATE_EXPIRED"]
        admin_contact = {
          first_name   = "John"
          last_name    = "Smith"
          email        = "jsmith@example.com"
          phone        = "1-617-555-6789"
          city         = "Cambridge"
          country_code = "US"
        }
        tech_contact = {
          first_name = "Janet"
          last_name  = "Smithson"
          email      = "jsmithson@akamai.com"
          phone      = "1-617-555-6789"
        }
        organization = {
          name             = "Example Corporation"
          phone            = "1-617-555-6789"
          address_line_one = "1234 Main St."
          city             = "Cambridge"
          region           = "MA"
          postal_code      = "02142"
          country_code     = "US"
        }
        csr = {
          country_code        = "US"
          city                = "Cambridge"
          organization        = "Example Corporation"
          organizational_unit = "IT"
          state               = "MA"
        }
        network_configuration = {
          geography               = "core"
          disallowed_tls_versions = ["TLSv1", "TLSv1_1"]
        }
      }
    }
  }

  assert {
    condition     = length(output.enrollment_ids) == 1 && output.enrollment_ids["web"] == "12345"
    error_message = "enrollment ID keyed by map key"
  }

  assert {
    condition     = akamai_cps_third_party_enrollment.enrollment["web"].secure_network == "enhanced-tls"
    error_message = "secure_network passes through"
  }

  assert {
    condition     = akamai_cps_third_party_enrollment.enrollment["web"].change_management == true
    error_message = "change_management passes through"
  }

  assert {
    condition     = akamai_cps_third_party_enrollment.enrollment["web"].exclude_sans == true
    error_message = "exclude_sans passes through"
  }

  assert {
    condition     = length(akamai_cps_third_party_enrollment.enrollment["web"].auto_approve_warnings) == 1
    error_message = "auto_approve_warnings pass through"
  }

  assert {
    condition     = akamai_cps_third_party_enrollment.enrollment["web"].network_configuration[0].geography == "core"
    error_message = "network_configuration passes through"
  }
}

run "rejects_bad_secure_network" {
  command = plan

  variables {
    enrollments = {
      "bad" = {
        common_name    = "www.example.com"
        secure_network = "tls13-only"
        sni_only       = true
        contract_id    = "ctr_C-0N7RAC7"
        admin_contact = {
          first_name   = "John"
          last_name    = "Smith"
          email        = "jsmith@example.com"
          phone        = "1-617-555-6789"
          city         = "Cambridge"
          country_code = "US"
        }
        tech_contact = {
          first_name = "Janet"
          last_name  = "Smithson"
          email      = "jsmithson@akamai.com"
          phone      = "1-617-555-6789"
        }
        organization = {
          name             = "Example Corporation"
          phone            = "1-617-555-6789"
          address_line_one = "1234 Main St."
          city             = "Cambridge"
          region           = "MA"
          postal_code      = "02142"
          country_code     = "US"
        }
        csr = {
          country_code        = "US"
          city                = "Cambridge"
          organization        = "Example Corporation"
          organizational_unit = "IT"
          state               = "MA"
        }
        network_configuration = {
          geography = "core"
        }
      }
    }
  }

  expect_failures = [var.enrollments]
}

run "rejects_bad_certificate_chain_type" {
  command = plan

  variables {
    enrollments = {
      "bad" = {
        common_name            = "www.example.com"
        secure_network         = "enhanced-tls"
        sni_only               = true
        contract_id            = "ctr_C-0N7RAC7"
        certificate_chain_type = "symantec2kroot"
        admin_contact = {
          first_name   = "John"
          last_name    = "Smith"
          email        = "jsmith@example.com"
          phone        = "1-617-555-6789"
          city         = "Cambridge"
          country_code = "US"
        }
        tech_contact = {
          first_name = "Janet"
          last_name  = "Smithson"
          email      = "jsmithson@akamai.com"
          phone      = "1-617-555-6789"
        }
        organization = {
          name             = "Example Corporation"
          phone            = "1-617-555-6789"
          address_line_one = "1234 Main St."
          city             = "Cambridge"
          region           = "MA"
          postal_code      = "02142"
          country_code     = "US"
        }
        csr = {
          country_code        = "US"
          city                = "Cambridge"
          organization        = "Example Corporation"
          organizational_unit = "IT"
          state               = "MA"
        }
        network_configuration = {
          geography = "core"
        }
      }
    }
  }

  expect_failures = [var.enrollments]
}

run "rejects_bad_geography" {
  command = plan

  variables {
    enrollments = {
      "bad" = {
        common_name    = "www.example.com"
        secure_network = "enhanced-tls"
        sni_only       = true
        contract_id    = "ctr_C-0N7RAC7"
        admin_contact = {
          first_name   = "John"
          last_name    = "Smith"
          email        = "jsmith@example.com"
          phone        = "1-617-555-6789"
          city         = "Cambridge"
          country_code = "US"
        }
        tech_contact = {
          first_name = "Janet"
          last_name  = "Smithson"
          email      = "jsmithson@akamai.com"
          phone      = "1-617-555-6789"
        }
        organization = {
          name             = "Example Corporation"
          phone            = "1-617-555-6789"
          address_line_one = "1234 Main St."
          city             = "Cambridge"
          region           = "MA"
          postal_code      = "02142"
          country_code     = "US"
        }
        csr = {
          country_code        = "US"
          city                = "Cambridge"
          organization        = "Example Corporation"
          organizational_unit = "IT"
          state               = "MA"
        }
        network_configuration = {
          geography = "europe"
        }
      }
    }
  }

  expect_failures = [var.enrollments]
}

run "rejects_blank_common_name" {
  command = plan

  variables {
    enrollments = {
      "bad" = {
        common_name    = "  "
        secure_network = "enhanced-tls"
        sni_only       = true
        contract_id    = "ctr_C-0N7RAC7"
        admin_contact = {
          first_name   = "John"
          last_name    = "Smith"
          email        = "jsmith@example.com"
          phone        = "1-617-555-6789"
          city         = "Cambridge"
          country_code = "US"
        }
        tech_contact = {
          first_name = "Janet"
          last_name  = "Smithson"
          email      = "jsmithson@akamai.com"
          phone      = "1-617-555-6789"
        }
        organization = {
          name             = "Example Corporation"
          phone            = "1-617-555-6789"
          address_line_one = "1234 Main St."
          city             = "Cambridge"
          region           = "MA"
          postal_code      = "02142"
          country_code     = "US"
        }
        csr = {
          country_code        = "US"
          city                = "Cambridge"
          organization        = "Example Corporation"
          organizational_unit = "IT"
          state               = "MA"
        }
        network_configuration = {
          geography = "core"
        }
      }
    }
  }

  expect_failures = [var.enrollments]
}
