mock_provider "cloudflare" {
  mock_resource "cloudflare_zero_trust_device_posture_rule" {
    defaults = {
      id      = "5f1a2b3c-4d5e-4f6a-8b9c-0d1e2f3a4b5c"
      enabled = true
    }
  }
}

run "wiring" {
  command = plan

  variables {
    account_id = "023e105f4ecef8ad9ca31a8372d0c353"

    rules = {
      "disk-encrypted" = {
        name        = "All disks encrypted"
        type        = "disk_encryption"
        description = "Require full-disk encryption on laptops"
        expiration  = "8h"
        match       = [{ platform = "mac" }, { platform = "windows" }]
        input = {
          require_all = true
          check_disks = ["/dev/disk1", "C:"]
        }
      }
      "edr-sentinelone" = {
        name = "SentinelOne active"
        type = "sentinelone"
        input = {
          connection_id = "9a8b7c6d-1111-2222-3333-444455556666"
          is_active     = true
        }
      }
    }
  }

  assert {
    condition     = output.rule_ids["disk-encrypted"] == "5f1a2b3c-4d5e-4f6a-8b9c-0d1e2f3a4b5c"
    error_message = "IDs keyed by map key"
  }

  assert {
    condition     = length(output.rule_ids) == 2
    error_message = "both rules created"
  }
}

run "rejects_unknown_type" {
  command = plan

  variables {
    account_id = "023e105f4ecef8ad9ca31a8372d0c353"

    rules = {
      "bad" = {
        name = "Bad type"
        type = "crystal_ball"
      }
    }
  }

  expect_failures = [var.rules]
}

run "rejects_bad_platform" {
  command = plan

  variables {
    account_id = "023e105f4ecef8ad9ca31a8372d0c353"

    rules = {
      "bad" = {
        name  = "Bad platform"
        type  = "file"
        match = [{ platform = "plan9" }]
        input = {
          path   = "/bin/cat"
          exists = true
        }
      }
    }
  }

  expect_failures = [var.rules]
}

run "rejects_empty_name" {
  command = plan

  variables {
    account_id = "023e105f4ecef8ad9ca31a8372d0c353"

    rules = {
      "bad" = {
        name = "   "
        type = "file"
      }
    }
  }

  expect_failures = [var.rules]
}
