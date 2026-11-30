mock_provider "akamai" {
  mock_resource "akamai_cloudlets_policy" {
    defaults = {
      id      = "12345"
      version = 1
    }
  }
  mock_resource "akamai_cloudlets_policy_activation" {
    defaults = {
      id     = "12345:staging"
      status = "active"
    }
  }
}

run "wiring" {
  command = plan

  variables {
    policies = {
      "redirector" = {
        name          = "campaign-redirector"
        cloudlet_code = "ER"
        group_id      = "grp_12345"
        match_rules   = "[{\"name\":\"redirect-campaign\"}]"
        activation = {
          network               = "staging"
          associated_properties = ["www-property"]
        }
      }
      "shared-audience" = {
        name          = "shared-audience"
        cloudlet_code = "AS"
        group_id      = "grp_12345"
        is_shared     = true
        activation = {
          network = "production"
        }
      }
    }
  }

  assert {
    condition     = length(output.policy_ids) == 2
    error_message = "both policies created, keyed by map key"
  }

  assert {
    condition     = output.policy_versions["redirector"] == 1
    error_message = "versions keyed by map key"
  }

  assert {
    condition     = length(keys(akamai_cloudlets_policy_activation.activation)) == 2
    error_message = "both entries with an activation get an activation resource"
  }

  assert {
    condition     = akamai_cloudlets_policy_activation.activation["redirector"].network == "staging"
    error_message = "network passes through"
  }

  assert {
    condition     = length(akamai_cloudlets_policy_activation.activation["redirector"].associated_properties) == 1
    error_message = "legacy activations carry associated_properties"
  }

  assert {
    condition     = akamai_cloudlets_policy_activation.activation["shared-audience"].associated_properties == null
    error_message = "shared activations must not carry associated_properties"
  }
}

run "rejects_bad_cloudlet_code" {
  command = plan

  variables {
    policies = {
      "bad" = {
        name          = "bad-policy"
        cloudlet_code = "REDIRECTOR"
        group_id      = "grp_12345"
      }
    }
  }

  expect_failures = [var.policies]
}

run "rejects_vp_in_shared_policy" {
  command = plan

  variables {
    policies = {
      "bad" = {
        name          = "bad-policy"
        cloudlet_code = "VP"
        group_id      = "grp_12345"
        is_shared     = true
      }
    }
  }

  expect_failures = [var.policies]
}

run "rejects_bad_network" {
  command = plan

  variables {
    policies = {
      "bad" = {
        name          = "bad-policy"
        cloudlet_code = "ER"
        group_id      = "grp_12345"
        activation = {
          network               = "development"
          associated_properties = ["www-property"]
        }
      }
    }
  }

  expect_failures = [var.policies]
}

run "rejects_legacy_activation_without_properties" {
  command = plan

  variables {
    policies = {
      "bad" = {
        name          = "bad-policy"
        cloudlet_code = "ER"
        group_id      = "grp_12345"
        activation = {
          network = "staging"
        }
      }
    }
  }

  expect_failures = [var.policies]
}

run "rejects_shared_activation_with_properties" {
  command = plan

  variables {
    policies = {
      "bad" = {
        name          = "bad-policy"
        cloudlet_code = "AS"
        group_id      = "grp_12345"
        is_shared     = true
        activation = {
          network               = "production"
          associated_properties = ["www-property"]
        }
      }
    }
  }

  expect_failures = [var.policies]
}

run "rejects_blank_name" {
  command = plan

  variables {
    policies = {
      "bad" = {
        name          = "  "
        cloudlet_code = "ER"
        group_id      = "grp_12345"
      }
    }
  }

  expect_failures = [var.policies]
}
