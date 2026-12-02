mock_provider "akamai" {
  mock_resource "akamai_gtm_domain" {
    defaults = {
      id = "example-domain"
    }
  }
  mock_resource "akamai_gtm_datacenter" {
    defaults = {
      id            = "example-domain:12345"
      datacenter_id = 12345
    }
  }
  mock_resource "akamai_gtm_property" {
    defaults = {
      id = "example-domain:example-property"
    }
  }
  mock_resource "akamai_gtm_resource" {
    defaults = {
      id = "example-domain:example-resource"
    }
  }
}

run "wiring" {
  command = plan

  variables {
    domain = {
      name     = "example-domain"
      type     = "weighted"
      contract = "ctr_1-AB12"
      group    = "grp_12345"
      comment  = "example gtm domain"
    }

    datacenters = {
      "dc-a" = {
        nickname  = "example-dc-a"
        city      = "Ashburn"
        country   = "US"
        continent = "NA"
        latitude  = 39.04
        longitude = -77.49
      }
      "dc-b" = {
        nickname  = "example-dc-b"
        city      = "Frankfurt"
        country   = "DE"
        continent = "EU"
        latitude  = 50.11
        longitude = 8.68
      }
    }

    properties = {
      "api-weighted" = {
        name                   = "example-api"
        type                   = "weighted"
        score_aggregation_type = "sum"
        handout_limit          = 1
        handout_mode           = "performRatio"
        traffic_targets = [
          {
            datacenter_key = "dc-a"
            enabled        = true
            weight         = 80
            precedence     = 1
          },
          {
            datacenter_key = "dc-b"
            enabled        = true
            weight         = 20
            precedence     = 2
          },
          {
            datacenter_id = 9988
            enabled       = true
            weight        = 10
          }
        ]
      }
      "static-home" = {
        name                   = "example-static"
        type                   = "static"
        score_aggregation_type = "sum"
        handout_limit          = 1
        handout_mode           = "performRatio"
        static_rr_set = [
          {
            type  = "A"
            ttl   = 60
            rdata = ["203.0.113.10", "203.0.113.11"]
          }
        ]
      }
    }

    resources = {
      "download-score" = {
        name             = "example-score"
        type             = "download-score"
        aggregation_type = "median"
        resource_instances = [
          {
            datacenter_key = "dc-a"
          }
        ]
      }
    }
  }

  assert {
    condition     = output.domain_name == "example-domain"
    error_message = "domain name output is the managed domain"
  }

  assert {
    condition     = output.datacenter_ids["dc-a"] == 12345
    error_message = "datacenter ID keyed by map key"
  }

  assert {
    condition     = output.datacenter_ids["dc-b"] == 12345
    error_message = "second datacenter keyed by map key"
  }

  assert {
    condition     = output.property_ids["api-weighted"] == "example-domain:example-property"
    error_message = "property ID keyed by map key"
  }

  assert {
    condition     = output.resource_ids["download-score"] == "example-domain:example-resource"
    error_message = "resource ID keyed by map key"
  }

  assert {
    condition     = akamai_gtm_property.property["api-weighted"].domain == "example-domain"
    error_message = "property carries the domain resource attribute (the destroy-ordering edge)"
  }

  assert {
    condition     = akamai_gtm_datacenter.datacenter["dc-a"].domain == "example-domain"
    error_message = "datacenter carries the domain resource attribute"
  }

  assert {
    condition     = akamai_gtm_resource.gtm_resource["download-score"].domain == "example-domain"
    error_message = "resource carries the domain resource attribute"
  }

  assert {
    condition     = akamai_gtm_property.property["api-weighted"].traffic_target[2].datacenter_id == 9988
    error_message = "external datacenter_id passes through unresolved"
  }
}

run "rejects_static_with_targets" {
  command = plan

  variables {
    domain = {
      name     = "example-domain"
      type     = "weighted"
      contract = "ctr_1-AB12"
      group    = "grp_12345"
    }

    datacenters = {
      "dc-a" = { nickname = "example-dc-a" }
    }

    properties = {
      "static-bad" = {
        name                   = "example-bad-static"
        type                   = "static"
        score_aggregation_type = "sum"
        handout_limit          = 1
        handout_mode           = "performRatio"
        traffic_targets = [
          {
            datacenter_key = "dc-a"
          }
        ]
      }
    }
  }

  expect_failures = [resource.akamai_gtm_property.property["static-bad"]]
}

run "rejects_non_static_without_targets" {
  command = plan

  variables {
    domain = {
      name     = "example-domain"
      type     = "weighted"
      contract = "ctr_1-AB12"
      group    = "grp_12345"
    }

    datacenters = {
      "dc-a" = { nickname = "example-dc-a" }
    }

    properties = {
      "weighted-bad" = {
        name                   = "example-bad-weighted"
        type                   = "weighted"
        score_aggregation_type = "sum"
        handout_limit          = 1
        handout_mode           = "performRatio"
      }
    }
  }

  expect_failures = [resource.akamai_gtm_property.property["weighted-bad"]]
}

run "rejects_unknown_datacenter_key_with_raw_id" {
  command = plan

  variables {
    domain = {
      name     = "example-domain"
      type     = "weighted"
      contract = "ctr_1-AB12"
      group    = "grp_12345"
    }

    datacenters = {
      "dc-a" = { nickname = "example-dc-a" }
    }

    properties = {
      "bad-key" = {
        name                   = "example-bad-key"
        type                   = "weighted"
        score_aggregation_type = "sum"
        handout_limit          = 1
        handout_mode           = "performRatio"
        traffic_targets = [
          {
            datacenter_key = "dc-typo"
            datacenter_id  = 9999
          }
        ]
      }
    }
  }

  expect_failures = [resource.akamai_gtm_property.property["bad-key"]]
}

run "rejects_unknown_datacenter_key_without_raw_id" {
  command = plan

  variables {
    domain = {
      name     = "example-domain"
      type     = "weighted"
      contract = "ctr_1-AB12"
      group    = "grp_12345"
    }

    datacenters = {
      "dc-a" = { nickname = "example-dc-a" }
    }

    properties = {
      "bad-key" = {
        name                   = "example-bad-key"
        type                   = "weighted"
        score_aggregation_type = "sum"
        handout_limit          = 1
        handout_mode           = "performRatio"
        traffic_targets = [
          {
            datacenter_key = "dc-typo"
          }
        ]
      }
    }
  }

  expect_failures = [resource.akamai_gtm_property.property["bad-key"]]
}

run "rejects_unresolved_target" {
  command = plan

  variables {
    domain = {
      name     = "example-domain"
      type     = "weighted"
      contract = "ctr_1-AB12"
      group    = "grp_12345"
    }

    properties = {
      "unresolved" = {
        name                   = "example-unresolved"
        type                   = "weighted"
        score_aggregation_type = "sum"
        handout_limit          = 1
        handout_mode           = "performRatio"
        traffic_targets = [
          {
            enabled = true
          }
        ]
      }
    }
  }

  expect_failures = [resource.akamai_gtm_property.property["unresolved"]]
}

run "rejects_unknown_resource_instance_key" {
  command = plan

  variables {
    domain = {
      name     = "example-domain"
      type     = "weighted"
      contract = "ctr_1-AB12"
      group    = "grp_12345"
    }

    datacenters = {
      "dc-a" = { nickname = "example-dc-a" }
    }

    resources = {
      "bad-key" = {
        name             = "example-bad-resource"
        type             = "download-score"
        aggregation_type = "median"
        resource_instances = [
          {
            datacenter_key = "dc-typo"
            datacenter_id  = 9999
          }
        ]
      }
    }
  }

  expect_failures = [resource.akamai_gtm_resource.gtm_resource["bad-key"]]
}

run "rejects_bad_domain_type" {
  command = plan

  variables {
    domain = {
      name     = "example-domain"
      type     = "bogus"
      contract = "ctr_1-AB12"
      group    = "grp_12345"
    }
  }

  expect_failures = [var.domain]
}

run "rejects_domain_type_case_insensitive_accepts_upper" {
  command = plan

  variables {
    domain = {
      name     = "example-domain"
      type     = "WEIGHTED"
      contract = "ctr_1-AB12"
      group    = "grp_12345"
    }
  }

  assert {
    condition     = output.domain_name == "example-domain"
    error_message = "upper-case domain.type passes (case-insensitive validation)"
  }
}

run "rejects_bad_sign_and_serve_algorithm" {
  command = plan

  variables {
    domain = {
      name                     = "example-domain"
      type                     = "weighted"
      contract                 = "ctr_1-AB12"
      group                    = "grp_12345"
      sign_and_serve           = true
      sign_and_serve_algorithm = "ECDSA_P256"
    }
  }

  expect_failures = [var.domain]
}

run "rejects_blank_nickname" {
  command = plan

  variables {
    domain = {
      name     = "example-domain"
      type     = "weighted"
      contract = "ctr_1-AB12"
      group    = "grp_12345"
    }

    datacenters = {
      "bad" = { nickname = "  " }
    }
  }

  expect_failures = [var.datacenters]
}

run "rejects_bad_dynamic_ttl" {
  command = plan

  variables {
    domain = {
      name     = "example-domain"
      type     = "weighted"
      contract = "ctr_1-AB12"
      group    = "grp_12345"
    }

    datacenters = {
      "dc-a" = { nickname = "example-dc-a" }
    }

    properties = {
      "bad-ttl" = {
        name                   = "example-bad-ttl"
        type                   = "weighted"
        score_aggregation_type = "sum"
        handout_limit          = 1
        handout_mode           = "performRatio"
        dynamic_ttl            = 10
        traffic_targets = [
          {
            datacenter_key = "dc-a"
          }
        ]
      }
    }
  }

  expect_failures = [var.properties]
}
