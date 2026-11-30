mock_provider "cloudflare" {
  mock_resource "cloudflare_zero_trust_list" {
    defaults = {
      id         = "8c6bf0a4-1234-4abc-9d01-6e7a2f5b8c99"
      list_count = 2
    }
  }
}

run "wiring" {
  command = plan

  variables {
    account_id = "023e105f4ecef8ad9ca31a8372d0c353"

    lists = {
      "corp-ips" = {
        name  = "Corporate egress IPs"
        type  = "IP"
        items = [{ value = "203.0.113.0/24" }, { value = "198.51.100.7" }]
      }
      "shell" = {
        name = "Later-populated list"
        type = "SERIAL"
      }
    }
  }

  assert {
    condition     = output.list_ids["corp-ips"] == "8c6bf0a4-1234-4abc-9d01-6e7a2f5b8c99"
    error_message = "IDs keyed by map key"
  }

  assert {
    condition     = toset(keys(output.list_item_counts)) == toset(["corp-ips", "shell"])
    error_message = "item counts exported per list, keyed by map key"
  }
}

run "rejects_unknown_type" {
  command = plan

  variables {
    account_id = "023e105f4ecef8ad9ca31a8372d0c353"

    lists = {
      "bad" = {
        name = "Bad type"
        type = "PEOPLE"
      }
    }
  }

  expect_failures = [var.lists]
}

run "rejects_empty_item_value" {
  command = plan

  variables {
    account_id = "023e105f4ecef8ad9ca31a8372d0c353"

    lists = {
      "bad" = {
        name  = "Bad item"
        type  = "IP"
        items = [{ value = "  " }]
      }
    }
  }

  expect_failures = [var.lists]
}

run "rejects_empty_name" {
  command = plan

  variables {
    account_id = "023e105f4ecef8ad9ca31a8372d0c353"

    lists = {
      "bad" = {
        name = "   "
        type = "IP"
      }
    }
  }

  expect_failures = [var.lists]
}
