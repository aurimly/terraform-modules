mock_provider "akamai" {
  mock_resource "akamai_cps_dv_enrollment" {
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
        common_name                           = "www.example.com"
        sans                                  = ["api.example.com"]
        secure_network                        = "enhanced-tls"
        sni_only                              = true
        signature_algorithm                   = "SHA-256"
        contract_id                           = "ctr_C-0N7RAC7"
        acknowledge_pre_verification_warnings = true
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
    condition     = akamai_cps_dv_enrollment.enrollment["web"].secure_network == "enhanced-tls"
    error_message = "secure_network passes through"
  }

  assert {
    condition     = akamai_cps_dv_enrollment.enrollment["web"].sni_only == true
    error_message = "sni_only passes through"
  }

  assert {
    condition     = akamai_cps_dv_enrollment.enrollment["web"].network_configuration[0].geography == "core"
    error_message = "network_configuration passes through"
  }

  assert {
    condition     = length(akamai_cps_dv_enrollment.enrollment["web"].sans) == 1
    error_message = "sans pass through"
  }
}

run "rejects_bad_secure_network" {
  command = plan

  variables {
    enrollments = {
      "bad" = {
        common_name         = "www.example.com"
        secure_network      = "tls13-only"
        sni_only            = true
        signature_algorithm = "SHA-256"
        contract_id         = "ctr_C-0N7RAC7"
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

run "rejects_bad_signature" {
  command = plan

  variables {
    enrollments = {
      "bad" = {
        common_name         = "www.example.com"
        secure_network      = "enhanced-tls"
        sni_only            = true
        signature_algorithm = "SHA-512"
        contract_id         = "ctr_C-0N7RAC7"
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
        common_name         = "www.example.com"
        secure_network      = "enhanced-tls"
        sni_only            = true
        signature_algorithm = "SHA-256"
        contract_id         = "ctr_C-0N7RAC7"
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

run "rejects_dns_names_with_enable_for_all_sans" {
  command = plan

  variables {
    enrollments = {
      "bad" = {
        common_name         = "www.example.com"
        secure_network      = "enhanced-tls"
        sni_only            = true
        signature_algorithm = "SHA-256"
        contract_id         = "ctr_C-0N7RAC7"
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
          geography           = "core"
          enable_for_all_sans = true
          dns_names           = ["www.example.com"]
        }
      }
    }
  }

  expect_failures = [var.enrollments]
}

run "rejects_sni_only_false_with_enable_for_all_sans" {
  command = plan

  variables {
    enrollments = {
      "bad" = {
        common_name         = "www.example.com"
        secure_network      = "enhanced-tls"
        sni_only            = false
        signature_algorithm = "SHA-256"
        contract_id         = "ctr_C-0N7RAC7"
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
          geography           = "core"
          enable_for_all_sans = true
        }
      }
    }
  }

  expect_failures = [var.enrollments]
}

run "rejects_enable_all_sans_false_without_dns_names" {
  command = plan

  variables {
    enrollments = {
      "bad" = {
        common_name         = "www.example.com"
        secure_network      = "enhanced-tls"
        sni_only            = true
        signature_algorithm = "SHA-256"
        contract_id         = "ctr_C-0N7RAC7"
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
          geography           = "core"
          enable_for_all_sans = false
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
        common_name         = "  "
        secure_network      = "enhanced-tls"
        sni_only            = true
        signature_algorithm = "SHA-256"
        contract_id         = "ctr_C-0N7RAC7"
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

run "passes_explicit_dns_names" {
  command = plan

  variables {
    enrollments = {
      "web" = {
        common_name         = "www.example.com"
        secure_network      = "enhanced-tls"
        sni_only            = true
        signature_algorithm = "SHA-256"
        contract_id         = "ctr_C-0N7RAC7"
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
          geography           = "core"
          enable_for_all_sans = false
          dns_names           = ["www.example.com"]
        }
      }
    }
  }

  assert {
    condition     = akamai_cps_dv_enrollment.enrollment["web"].network_configuration[0].enable_for_all_sans == false
    error_message = "explicit enable_for_all_sans=false with dns_names plans"
  }
}
