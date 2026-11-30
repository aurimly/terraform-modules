mock_provider "akamai" {
  mock_resource "akamai_edge_hostname" {
    defaults = {
      id = "ehn_12345"
    }
  }
}

run "wiring" {
  command = plan

  variables {
    edge_hostnames = {
      "web" = {
        edge_hostname = "www.example.com.edgesuite.net"
        contract_id   = "ctr_C-0N7RAC7"
        group_id      = "grp_12345"
        product_id    = "prd_SPM"
        ip_behavior   = "IPV4"
        ttl           = 300
        status_update_email = [
          "ops@example.com",
        ]
      }
      "secure" = {
        edge_hostname         = "secure.example.com.edgekey.net"
        contract_id           = "ctr_C-0N7RAC7"
        group_id              = "grp_12345"
        product_id            = "prd_Fresa"
        ip_behavior           = "IPV6_PERFORMANCE"
        certificate           = 12345
        use_cases             = jsonencode([{ type = "GLOBAL", option = "LIVE", useCase = "Segmented_Media_Mode" }])
        https_service_binding = "H2"
      }
    }
  }

  assert {
    condition     = length(output.edge_hostname_ids) == 2
    error_message = "both edge hostnames created, keyed by map key"
  }

  assert {
    condition     = output.edge_hostname_ids["web"] == "ehn_12345"
    error_message = "IDs keyed by map key"
  }

  assert {
    condition     = akamai_edge_hostname.edge_hostname["web"].ip_behavior == "IPV4" && akamai_edge_hostname.edge_hostname["web"].ttl == 300
    error_message = "ip_behavior and ttl pass through"
  }

  assert {
    condition     = akamai_edge_hostname.edge_hostname["secure"].certificate == 12345 && akamai_edge_hostname.edge_hostname["secure"].https_service_binding == "H2"
    error_message = "enhanced TLS certificate and service binding pass through"
  }

  assert {
    condition     = akamai_edge_hostname.edge_hostname["secure"].use_cases == jsonencode([{ type = "GLOBAL", option = "LIVE", useCase = "Segmented_Media_Mode" }])
    error_message = "use_cases JSON passes through"
  }
}

run "rejects_bad_ip_behavior" {
  command = plan

  variables {
    edge_hostnames = {
      "bad" = {
        edge_hostname = "www.example.com.edgesuite.net"
        contract_id   = "ctr_C-0N7RAC7"
        group_id      = "grp_12345"
        product_id    = "prd_SPM"
        ip_behavior   = "IPV6"
      }
    }
  }

  expect_failures = [var.edge_hostnames]
}

run "rejects_edgekey_without_certificate" {
  command = plan

  variables {
    edge_hostnames = {
      "bad" = {
        edge_hostname = "secure.example.com.edgekey.net"
        contract_id   = "ctr_C-0N7RAC7"
        group_id      = "grp_12345"
        product_id    = "prd_Fresa"
        ip_behavior   = "IPV4"
      }
    }
  }

  expect_failures = [var.edge_hostnames]
}

run "rejects_blank_edge_hostname" {
  command = plan

  variables {
    edge_hostnames = {
      "bad" = {
        edge_hostname = "  "
        contract_id   = "ctr_C-0N7RAC7"
        group_id      = "grp_12345"
        product_id    = "prd_SPM"
        ip_behavior   = "IPV4"
      }
    }
  }

  expect_failures = [var.edge_hostnames]
}

run "rejects_bad_service_binding" {
  command = plan

  variables {
    edge_hostnames = {
      "bad" = {
        edge_hostname         = "www.example.com.edgesuite.net"
        contract_id           = "ctr_C-0N7RAC7"
        group_id              = "grp_12345"
        product_id            = "prd_SPM"
        ip_behavior           = "IPV4"
        https_service_binding = "HTTP2"
      }
    }
  }

  expect_failures = [var.edge_hostnames]
}

run "rejects_certificate_zero" {
  command = plan

  variables {
    edge_hostnames = {
      "bad" = {
        edge_hostname = "secure.example.com.edgekey.net"
        contract_id   = "ctr_C-0N7RAC7"
        group_id      = "grp_12345"
        product_id    = "prd_Fresa"
        ip_behavior   = "IPV4"
        certificate   = 0
      }
    }
  }

  expect_failures = [var.edge_hostnames]
}

run "rejects_bad_use_cases_json" {
  command = plan

  variables {
    edge_hostnames = {
      "bad" = {
        edge_hostname = "www.example.com.edgesuite.net"
        contract_id   = "ctr_C-0N7RAC7"
        group_id      = "grp_12345"
        product_id    = "prd_SPM"
        ip_behavior   = "IPV4"
        use_cases     = "not-json"
      }
    }
  }

  expect_failures = [var.edge_hostnames]
}
