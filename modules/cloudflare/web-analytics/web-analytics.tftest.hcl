mock_provider "cloudflare" {
  mock_resource "cloudflare_web_analytics_site" {
    defaults = {
      id         = "0a1b2c3d4e5f60718293a4b5c6d7e8f9"
      site_tag   = "0a1b2c3d4e5f60718293a4b5c6d7e8f9"
      site_token = "a1b2c3d4e5f60718293a4b5c6d7e8f9a"
      created    = "2026-01-01T00:00:00Z"
      rules      = []
      ruleset = {
        enabled   = true
        id        = "f9e8d7c6b5a4938271605f4e3d2c1b0a"
        zone_name = "example.com"
        zone_tag  = "11111111111111111111111111111111"
      }
    }
  }
}

run "empty_sites" {
  command = plan

  variables {
    sites = {}
  }

  assert {
    condition     = length(output.site_ids) == 0 && length(output.site_tags) == 0 && length(output.site_tokens) == 0 && length(output.ruleset_ids) == 0
    error_message = "empty sites map produces no resources and empty keyed outputs"
  }
}

run "proxied_site" {
  command = plan

  variables {
    account_id = "11111111111111111111111111111111"

    sites = {
      "proxied" = {
        zone_tag     = "22222222222222222222222222222222"
        auto_install = true
        enabled      = true
        lite         = false
      }
    }
  }

  assert {
    condition     = keys(output.site_ids) == ["proxied"] && keys(output.site_tags) == ["proxied"] && keys(output.site_tokens) == ["proxied"] && keys(output.ruleset_ids) == ["proxied"]
    error_message = "all output maps keyed by input map keys"
  }

  assert {
    condition     = output.site_ids["proxied"] == "0a1b2c3d4e5f60718293a4b5c6d7e8f9"
    error_message = "site ID keyed by map key"
  }

  assert {
    condition     = output.site_tags["proxied"] == "0a1b2c3d4e5f60718293a4b5c6d7e8f9"
    error_message = "site tag keyed by map key"
  }

  assert {
    condition     = output.site_tokens["proxied"] == "a1b2c3d4e5f60718293a4b5c6d7e8f9a"
    error_message = "site token keyed by map key"
  }

  assert {
    condition     = output.ruleset_ids["proxied"] == "f9e8d7c6b5a4938271605f4e3d2c1b0a"
    error_message = "ruleset ID keyed by map key"
  }
}

run "gray_cloud_site" {
  command = plan

  variables {
    sites = {
      "gray" = {
        account_id   = "33333333333333333333333333333333"
        host         = "example.com"
        auto_install = false
      }
    }
  }

  assert {
    condition     = keys(output.site_ids) == ["gray"] && keys(output.site_tags) == ["gray"] && keys(output.site_tokens) == ["gray"] && keys(output.ruleset_ids) == ["gray"]
    error_message = "per-site account_id and host accepted with auto_install false, all outputs keyed"
  }
}

run "minimal_proxied_site" {
  command = plan

  variables {
    account_id = "11111111111111111111111111111111"

    sites = {
      "minimal" = {
        zone_tag     = "22222222222222222222222222222222"
        auto_install = true
      }
    }
  }

  assert {
    condition     = keys(output.site_ids) == ["minimal"] && keys(output.site_tags) == ["minimal"] && keys(output.site_tokens) == ["minimal"] && keys(output.ruleset_ids) == ["minimal"]
    error_message = "minimal proxied site accepted, all outputs keyed"
  }
}

run "gray_cloud_auto_install_true_accepted" {
  command = plan

  variables {
    account_id = "11111111111111111111111111111111"

    sites = {
      "gray" = {
        host         = "example.com"
        auto_install = true
      }
    }
  }

  assert {
    condition     = keys(output.site_ids) == ["gray"] && keys(output.site_tags) == ["gray"] && keys(output.site_tokens) == ["gray"] && keys(output.ruleset_ids) == ["gray"]
    error_message = "auto_install true with host is accepted at plan time, all outputs keyed"
  }
}

run "missing_target_fails" {
  command = plan

  variables {
    account_id = "11111111111111111111111111111111"

    sites = {
      "missing" = {
        auto_install = true
      }
    }
  }

  expect_failures = [var.sites]
}

run "blank_targets_fail" {
  command = plan

  variables {
    account_id = "11111111111111111111111111111111"

    sites = {
      "blank" = {
        zone_tag     = "  "
        host         = ""
        auto_install = true
      }
    }
  }

  expect_failures = [var.sites]
}

run "zone_with_blank_host_fails" {
  command = plan

  variables {
    account_id = "11111111111111111111111111111111"

    sites = {
      "mixed" = {
        zone_tag     = "22222222222222222222222222222222"
        host         = " "
        auto_install = true
      }
    }
  }

  expect_failures = [var.sites]
}

run "host_with_empty_zone_tag_fails" {
  command = plan

  variables {
    account_id = "11111111111111111111111111111111"

    sites = {
      "mixed" = {
        zone_tag     = ""
        host         = "example.com"
        auto_install = true
      }
    }
  }

  expect_failures = [var.sites]
}

run "both_targets_fail" {
  command = plan

  variables {
    account_id = "11111111111111111111111111111111"

    sites = {
      "both" = {
        zone_tag     = "22222222222222222222222222222222"
        host         = "example.com"
        auto_install = true
      }
    }
  }

  expect_failures = [var.sites]
}

run "enabled_true_auto_install_false_fails" {
  command = plan

  variables {
    account_id = "11111111111111111111111111111111"

    sites = {
      "broken" = {
        zone_tag     = "22222222222222222222222222222222"
        auto_install = false
        enabled      = true
      }
    }
  }

  expect_failures = [var.sites]
}

run "enabled_true_auto_install_null_fails" {
  command = plan

  variables {
    account_id = "11111111111111111111111111111111"

    sites = {
      "broken" = {
        zone_tag     = "22222222222222222222222222222222"
        auto_install = null
        enabled      = true
      }
    }
  }

  expect_failures = [var.sites]
}

run "enabled_false_auto_install_false_fails" {
  command = plan

  variables {
    account_id = "11111111111111111111111111111111"

    sites = {
      "broken" = {
        zone_tag     = "22222222222222222222222222222222"
        auto_install = false
        enabled      = false
      }
    }
  }

  expect_failures = [var.sites]
}

run "enabled_false_auto_install_null_fails" {
  command = plan

  variables {
    account_id = "11111111111111111111111111111111"

    sites = {
      "broken" = {
        zone_tag     = "22222222222222222222222222222222"
        auto_install = null
        enabled      = false
      }
    }
  }

  expect_failures = [var.sites]
}

run "auto_install_null_fails" {
  command = plan

  variables {
    account_id = "11111111111111111111111111111111"

    sites = {
      "broken" = {
        zone_tag     = "22222222222222222222222222222222"
        auto_install = null
      }
    }
  }

  expect_failures = [var.sites]
}

run "blank_account_override_fails" {
  command = plan

  variables {
    account_id = "11111111111111111111111111111111"

    sites = {
      "blank" = {
        account_id   = "  "
        zone_tag     = "22222222222222222222222222222222"
        auto_install = true
      }
    }
  }

  expect_failures = [var.sites]
}

run "empty_account_override_fails" {
  command = plan

  variables {
    account_id = "11111111111111111111111111111111"

    sites = {
      "empty" = {
        account_id   = ""
        zone_tag     = "22222222222222222222222222222222"
        auto_install = true
      }
    }
  }

  expect_failures = [var.sites]
}

run "missing_account_fails" {
  command = plan

  variables {
    sites = {
      "orphan" = {
        zone_tag     = "22222222222222222222222222222222"
        auto_install = true
      }
    }
  }

  expect_failures = [resource.cloudflare_web_analytics_site.site["orphan"]]
}
