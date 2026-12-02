mock_provider "akamai" {
  mock_resource "akamai_edgeworker" {
    defaults = {
      id      = "12345"
      version = "1"
    }
  }
  mock_resource "akamai_edgeworkers_activation" {
    defaults = {
      id = "12345:STAGING"
    }
  }
  mock_resource "akamai_edgekv" {
    defaults = {
      id = "abdata:staging"
    }
  }
  mock_resource "akamai_edgekv_group_items" {
    defaults = {
      id = "abdata:staging:variants"
    }
  }
}

run "wiring" {
  command = plan

  variables {
    edgeworkers = {
      "ab-test" = {
        name             = "example-ab-test"
        group_id         = "grp_12345"
        resource_tier_id = 100
        local_bundle     = "ab-test.tgz"
        activation = {
          network = "STAGING"
        }
      }
    }
    edgekv_namespaces = {
      "ab-data" = {
        namespace_name       = "abdata"
        network              = "staging"
        retention_in_seconds = 86400
        group_id             = 12345
        geo_location         = "US"
      }
    }
    edgekv_groups = {
      "ab-variants" = {
        namespace_key = "ab-data"
        network       = "staging"
        group_name    = "variants"
        items = {
          "enabled" = "true"
        }
      }
    }
  }

  assert {
    condition     = length(output.edgeworker_ids) == 1
    error_message = "the edgeworker is created, keyed by map key"
  }

  assert {
    condition     = output.edgeworker_versions["ab-test"] == "1"
    error_message = "versions keyed by map key"
  }

  assert {
    condition     = akamai_edgeworkers_activation.activation["ab-test"].network == "STAGING"
    error_message = "activation network passes through"
  }

  assert {
    condition     = output.edgekv_namespaces["ab-data"] == akamai_edgekv.namespace["ab-data"].namespace_name
    error_message = "EdgeKV namespace output resolves from the resource attribute"
  }

  assert {
    condition     = akamai_edgekv_group_items.group_items["ab-variants"].namespace_name == akamai_edgekv.namespace["ab-data"].namespace_name
    error_message = "group items reference the namespace resource (ordered destroy)"
  }

  assert {
    condition     = output.edgekv_group_item_counts["ab-variants"] == 1
    error_message = "item counts keyed by map key"
  }
}

run "rejects_bad_activation_network" {
  command = plan

  variables {
    edgeworkers = {
      "bad" = {
        name             = "bad-edgeworker"
        group_id         = "grp_12345"
        resource_tier_id = 100
        activation = {
          network = "staging"
        }
      }
    }
    edgekv_namespaces = {}
    edgekv_groups     = {}
  }

  expect_failures = [var.edgeworkers]
}

run "rejects_bad_edgekv_network" {
  command = plan

  variables {
    edgeworkers = {}
    edgekv_namespaces = {
      "bad" = {
        namespace_name       = "badns"
        network              = "PRODUCTION"
        retention_in_seconds = 86400
        group_id             = 12345
      }
    }
    edgekv_groups = {}
  }

  expect_failures = [var.edgekv_namespaces]
}

run "rejects_geo_on_staging" {
  command = plan

  variables {
    edgeworkers = {}
    edgekv_namespaces = {
      "bad" = {
        namespace_name       = "badns"
        network              = "staging"
        retention_in_seconds = 86400
        group_id             = 12345
        geo_location         = "EU"
      }
    }
    edgekv_groups = {}
  }

  expect_failures = [var.edgekv_namespaces]
}

run "rejects_bad_retention" {
  command = plan

  variables {
    edgeworkers = {}
    edgekv_namespaces = {
      "bad" = {
        namespace_name       = "badns"
        network              = "production"
        retention_in_seconds = 3600
        group_id             = 12345
      }
    }
    edgekv_groups = {}
  }

  expect_failures = [var.edgekv_namespaces]
}

run "rejects_long_namespace_name" {
  command = plan

  variables {
    edgeworkers = {}
    edgekv_namespaces = {
      "bad" = {
        namespace_name       = "this-name-is-way-longer-than-32-chars"
        network              = "production"
        retention_in_seconds = 0
        group_id             = 12345
      }
    }
    edgekv_groups = {}
  }

  expect_failures = [var.edgekv_namespaces]
}

run "rejects_blank_edgeworker_name" {
  command = plan

  variables {
    edgeworkers = {
      "bad" = {
        name             = "  "
        group_id         = "grp_12345"
        resource_tier_id = 100
      }
    }
    edgekv_namespaces = {}
    edgekv_groups     = {}
  }

  expect_failures = [var.edgeworkers]
}

run "rejects_group_network_mismatch" {
  command = plan

  variables {
    edgeworkers = {}
    edgekv_namespaces = {
      "ns" = {
        namespace_name       = "okns"
        network              = "staging"
        retention_in_seconds = 0
        group_id             = 12345
      }
    }
    edgekv_groups = {
      "bad" = {
        namespace_key = "ns"
        network       = "production"
        group_name    = "variants"
        items = {
          "enabled" = "true"
        }
      }
    }
  }

  expect_failures = [akamai_edgekv_group_items.group_items]
}
