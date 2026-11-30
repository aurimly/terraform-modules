mock_provider "cloudflare" {
  mock_resource "cloudflare_zero_trust_gateway_policy" {
    defaults = {
      id      = "e550df71-7d8b-46a1-b4d1-3f2a5c6d7e8f"
      version = 1
    }
  }
}

run "wiring" {
  command = plan

  variables {
    account_id = "023e105f4ecef8ad9ca31a8372d0c353"

    policies = {
      "dns-block" = {
        name       = "Block security categories"
        action     = "block"
        filters    = ["dns"]
        traffic    = "any(dns.security_category[*] in {68})"
        precedence = 10
        rule_settings = {
          block_page_enabled = true
          block_reason       = "Blocked by security policy"
          notification_settings = {
            enabled = true
            msg     = "Contact IT"
          }
        }
      }
      "http-headers" = {
        name    = "Mark internal apps"
        action  = "allow"
        filters = ["http"]
        traffic = "any(http.request.domains[*] == \"app.example.com\")"
        rule_settings = {
          add_headers = {
            "X-Forwarded-By" = ["gateway"]
          }
        }
      }
    }
  }

  assert {
    condition     = cloudflare_zero_trust_gateway_policy.policy["http-headers"].enabled == true
    error_message = "rules default to enabled; an omitted enabled must not plan as false"
  }

  assert {
    condition     = output.policy_ids["dns-block"] == "e550df71-7d8b-46a1-b4d1-3f2a5c6d7e8f"
    error_message = "IDs keyed by map key"
  }

  assert {
    condition     = length(output.policy_ids) == 2
    error_message = "both rules created"
  }
}

run "rejects_unknown_action" {
  command = plan

  variables {
    account_id = "023e105f4ecef8ad9ca31a8372d0c353"

    policies = {
      "bad" = {
        name   = "Bad action"
        action = "nuke"
      }
    }
  }

  expect_failures = [var.policies]
}

run "rejects_two_filters" {
  command = plan

  variables {
    account_id = "023e105f4ecef8ad9ca31a8372d0c353"

    policies = {
      "bad" = {
        name    = "Two filters"
        action  = "block"
        filters = ["dns", "http"]
      }
    }
  }

  expect_failures = [var.policies]
}

run "rejects_empty_traffic" {
  command = plan

  variables {
    account_id = "023e105f4ecef8ad9ca31a8372d0c353"

    policies = {
      "bad" = {
        name    = "Empty traffic"
        action  = "block"
        filters = ["dns"]
        traffic = "   "
      }
    }
  }

  expect_failures = [var.policies]
}

run "rejects_empty_name" {
  command = plan

  variables {
    account_id = "023e105f4ecef8ad9ca31a8372d0c353"

    policies = {
      "bad" = {
        name   = "   "
        action = "allow"
      }
    }
  }

  expect_failures = [var.policies]
}
