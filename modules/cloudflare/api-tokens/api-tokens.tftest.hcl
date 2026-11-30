mock_provider "cloudflare" {
  mock_resource "cloudflare_api_token" {
    defaults = {
      id    = "6jKdGez3ogTnLZtwPqFWS1N8cZjmAXhf"
      value = "mock-token-value"
    }
  }
}

run "wiring" {
  command = plan

  variables {
    tokens = {
      "ci-deploy" = {
        name       = "CI deploy"
        status     = "active"
        expires_on = "2027-10-01T00:00:00Z"
        not_before = "2026-10-01T00:00:00Z"
        condition = {
          request_ip = {
            in     = ["203.0.113.0/24"]
            not_in = ["198.51.100.0/24"]
          }
        }
        policies = [
          {
            effect            = "allow"
            permission_groups = ["1a71c399035b4950a1bd1466bbe4f420"]
            resources = {
              "com.cloudflare.api.account.b67e14daa5f8dceeb91fe5449ba496eb" = "*"
            }
          },
          {
            effect            = "deny"
            permission_groups = ["8b47d2786a534c08a1f94ee8f9f599ef"]
            resources = {
              "com.cloudflare.api.account.b67e14daa5f8dceeb91fe5449ba496eb" = jsonencode({ "com.cloudflare.api.account.zone.d34720cbe0e94e6fabc9cdd5e0d5c707" = "*" })
            }
          },
        ]
      }
      "dns-only" = {
        name = "DNS editor"
        policies = [
          {
            effect            = "allow"
            permission_groups = ["8b47d2786a534c08a1f94ee8f9f599ef"]
            resources = {
              "com.cloudflare.api.account.zone.d34720cbe0e94e6fabc9cdd5e0d5c707" = "*"
            }
          },
        ]
      }
    }
  }

  assert {
    condition     = length(output.token_ids) == 2
    error_message = "both tokens created, keyed by map key"
  }

  assert {
    condition     = cloudflare_api_token.token["dns-only"].name == "DNS editor"
    error_message = "minimal token wires name only"
  }

  assert {
    condition     = cloudflare_api_token.token["ci-deploy"].policies[0].effect == "allow"
    error_message = "policies pass through with effect"
  }

  assert {
    condition     = cloudflare_api_token.token["ci-deploy"].policies[0].resources == jsonencode({ "com.cloudflare.api.account.b67e14daa5f8dceeb91fe5449ba496eb" = "*" })
    error_message = "scope map is encoded to the API's JSON form"
  }

  assert {
    condition     = cloudflare_api_token.token["ci-deploy"].policies[0].permission_groups[0].id == "1a71c399035b4950a1bd1466bbe4f420"
    error_message = "permission group IDs become id attributes"
  }

  assert {
    condition     = cloudflare_api_token.token["ci-deploy"].policies[1].resources == jsonencode({ "com.cloudflare.api.account.b67e14daa5f8dceeb91fe5449ba496eb" = { "com.cloudflare.api.account.zone.d34720cbe0e94e6fabc9cdd5e0d5c707" = "*" } })
    error_message = "inline-JSON scope values become nested scope maps in the API's JSON form"
  }

  assert {
    condition     = cloudflare_api_token.token["ci-deploy"].expires_on == "2027-10-01T00:00:00Z" && cloudflare_api_token.token["ci-deploy"].not_before == "2026-10-01T00:00:00Z"
    error_message = "expiry window passes through"
  }

  assert {
    condition     = cloudflare_api_token.token["ci-deploy"].status == "active"
    error_message = "status passes through"
  }

  assert {
    condition     = cloudflare_api_token.token["ci-deploy"].condition.request_ip.in[0] == "203.0.113.0/24" && cloudflare_api_token.token["ci-deploy"].condition.request_ip.not_in[0] == "198.51.100.0/24"
    error_message = "condition passes through"
  }
}

run "rejects_bad_effect" {
  command = plan

  variables {
    tokens = {
      "bad" = {
        name = "Bad effect"
        policies = [
          {
            effect            = "grant"
            permission_groups = ["1a71c399035b4950a1bd1466bbe4f420"]
            resources = {
              "com.cloudflare.api.account.b67e14daa5f8dceeb91fe5449ba496eb" = "*"
            }
          },
        ]
      }
    }
  }

  expect_failures = [var.tokens]
}

run "rejects_empty_name" {
  command = plan

  variables {
    tokens = {
      "bad" = {
        name = "   "
        policies = [
          {
            effect            = "allow"
            permission_groups = ["1a71c399035b4950a1bd1466bbe4f420"]
            resources = {
              "com.cloudflare.api.account.b67e14daa5f8dceeb91fe5449ba496eb" = "*"
            }
          },
        ]
      }
    }
  }

  expect_failures = [var.tokens]
}

run "rejects_empty_resources" {
  command = plan

  variables {
    tokens = {
      "bad" = {
        name = "Empty resources"
        policies = [
          {
            effect            = "allow"
            permission_groups = ["1a71c399035b4950a1bd1466bbe4f420"]
            resources         = {}
          },
        ]
      }
    }
  }

  expect_failures = [var.tokens]
}

run "rejects_no_permission_groups" {
  command = plan

  variables {
    tokens = {
      "bad" = {
        name = "No permission groups"
        policies = [
          {
            effect            = "allow"
            permission_groups = []
            resources = {
              "com.cloudflare.api.account.b67e14daa5f8dceeb91fe5449ba496eb" = "*"
            }
          },
        ]
      }
    }
  }

  expect_failures = [var.tokens]
}

run "rejects_bad_status" {
  command = plan

  variables {
    tokens = {
      "bad" = {
        name   = "Bad status"
        status = "revoked"
        policies = [
          {
            effect            = "allow"
            permission_groups = ["1a71c399035b4950a1bd1466bbe4f420"]
            resources = {
              "com.cloudflare.api.account.b67e14daa5f8dceeb91fe5449ba496eb" = "*"
            }
          },
        ]
      }
    }
  }

  expect_failures = [var.tokens]
}
