mock_provider "akamai" {
  mock_resource "akamai_iam_group" {
    defaults = {
      id = "12345"
    }
  }
  mock_resource "akamai_iam_role" {
    defaults = {
      id = "67890"
    }
  }
  mock_resource "akamai_iam_user" {
    defaults = {
      id        = "identity-user"
      user_name = "user@example.com"
    }
  }
  mock_resource "akamai_iam_api_client" {
    defaults = {
      client_id    = "client-1"
      access_token = "access-token"
      base_url     = "https://example.com"
    }
  }
  mock_resource "akamai_iam_cidr_block" {
    defaults = {
      cidr_block_id = 111
    }
  }
  mock_resource "akamai_iam_blocked_user_properties" {
    defaults = {
      id = "identity-user:12345"
    }
  }
}

run "wiring" {
  command = plan

  variables {
    groups = {
      root = {
        name            = "example-root"
        parent_group_id = 1
      }
      child = {
        name            = "example-child"
        parent_group_id = 12345
      }
    }

    roles = {
      operator = {
        name          = "example-operator"
        description   = "Example operator role"
        granted_roles = [67890]
      }
    }

    users = {
      structured = {
        first_name = "Example"
        last_name  = "User"
        email      = "user@example.com"
        country    = "US"
        auth_grants = [
          {
            group_key = "child"
            role_key  = "operator"
            sub_grants = [
              {
                group_key = "child"
                role_id   = 999
              }
            ]
          },
          {
            group_key = "root"
          }
        ]
      }
      raw = {
        first_name       = "Raw"
        last_name        = "User"
        email            = "raw@example.com"
        country          = "US"
        auth_grants_json = jsonencode([{ groupId = 12345, isBlocked = false }])
      }
    }

    api_clients = {
      example = {
        client_name      = "example-client"
        client_type      = "CLIENT"
        authorized_users = ["user@example.com"]
        group_access = {
          clone_authorized_user_groups = false
          groups = [
            {
              group_key = "child"
              role_key  = "operator"
            }
          ]
        }
        api_access = {
          all_accessible_apis = false
          apis = [
            {
              api_id       = 1
              access_level = "READ-ONLY"
            }
          ]
        }
      }
    }

    cidr_blocks = {
      office = {
        cidr_block = "203.0.113.0/24"
        enabled    = true
      }
    }

    ip_allowlist = {
      enable = false
    }

    blocked_user_properties = {
      example = {
        user_key     = "structured"
        group_key    = "child"
        property_ids = [12345]
      }
    }
  }

  assert {
    condition     = length(akamai_iam_user.user) == 2
    error_message = "expected two users"
  }

  assert {
    condition     = length(akamai_iam_user.user["structured"].user_notifications) == 0
    error_message = "omitted user_notifications must render no block"
  }

  assert {
    condition     = length(akamai_iam_api_client.api_client) == 1
    error_message = "expected one API client"
  }

  assert {
    condition     = length(akamai_iam_api_client.api_client["example"].group_access.groups) == 1
    error_message = "the API client must carry one group entry"
  }

  assert {
    condition     = akamai_iam_api_client.api_client["example"].api_access.all_accessible_apis == false
    error_message = "the API client must use an explicit API list"
  }

  assert {
    condition     = length(akamai_iam_api_client.api_client["example"].api_access.apis) == 1
    error_message = "the API client must carry one explicit API"
  }

  assert {
    condition     = akamai_iam_user.user["raw"].auth_grants_json == jsonencode([{ groupId = 12345, isBlocked = false }])
    error_message = "the auth_grants_json escape hatch must pass through unchanged"
  }

  assert {
    condition     = length(akamai_iam_cidr_block.cidr_block) == 1
    error_message = "expected one CIDR block"
  }

  assert {
    condition     = length(akamai_iam_blocked_user_properties.blocked) == 1
    error_message = "expected one blocked-properties entry"
  }

  assert {
    condition     = contains(keys(output.group_ids), "root") && contains(keys(output.group_ids), "child")
    error_message = "group_ids must be keyed like the input groups"
  }

  assert {
    condition     = contains(keys(output.api_client_credentials), "example")
    error_message = "api_client_credentials must be keyed like the input API clients"
  }
}

run "auth_grants_composition" {
  command = apply

  variables {
    groups = {
      root = {
        name            = "example-root"
        parent_group_id = 1
      }
    }

    roles = {
      operator = {
        name          = "example-operator"
        description   = "Example operator role"
        granted_roles = [67890]
      }
    }

    users = {
      structured = {
        first_name = "Example"
        last_name  = "User"
        email      = "user@example.com"
        country    = "US"
        auth_grants = [
          {
            group_key = "root"
            role_key  = "operator"
            sub_grants = [
              {
                group_key = "root"
                role_id   = 999
              }
            ]
          },
          {
            group_key = "root"
          }
        ]
      }
    }

    ip_allowlist = {
      enable = false
    }

    blocked_user_properties = {
      structured = {
        user_key     = "structured"
        group_key    = "root"
        property_ids = [12345]
      }
    }
  }

  assert {
    condition     = jsondecode(akamai_iam_user.user["structured"].auth_grants_json)[0].groupId == 12345
    error_message = "an in-module group key must resolve to the group ID"
  }

  assert {
    condition     = jsondecode(akamai_iam_user.user["structured"].auth_grants_json)[0].roleId == 67890
    error_message = "an in-module role key must resolve to the role ID"
  }

  assert {
    condition     = jsondecode(akamai_iam_user.user["structured"].auth_grants_json)[0].subGroups[0].groupId == 12345
    error_message = "a sub-grant group key must resolve to the group ID"
  }

  assert {
    condition     = !contains(keys(jsondecode(akamai_iam_user.user["structured"].auth_grants_json)[1]), "roleId")
    error_message = "a role-less grant must omit roleId"
  }

  assert {
    condition     = akamai_iam_blocked_user_properties.blocked["structured"].identity_id == "identity-user"
    error_message = "a blocked-properties user_key must resolve to the user identity ID"
  }

  assert {
    condition     = akamai_iam_blocked_user_properties.blocked["structured"].group_id == 12345
    error_message = "a blocked-properties group_key must resolve to the group ID"
  }

  assert {
    condition     = output.ip_allowlist_enabled == false
    error_message = "a managed allowlist must expose its enable flag"
  }
}

run "purge_options" {
  command = plan

  variables {
    api_clients = {
      purge = {
        client_name      = "example-purge"
        client_type      = "CLIENT"
        authorized_users = ["user@example.com"]
        group_access = {
          clone_authorized_user_groups = true
        }
        api_access = {
          all_accessible_apis = true
        }
        purge_options = {
          can_purge_by_cache_tag = false
          can_purge_by_cp_code   = true
          cp_code_access = {
            all_current_and_new_cp_codes = true
          }
        }
      }
    }
  }

  assert {
    condition     = length(akamai_iam_api_client.api_client) == 1
    error_message = "expected the Fast Purge API client"
  }
}

run "accepts_scoped_cp_codes" {
  command = plan

  variables {
    api_clients = {
      scoped = {
        client_name      = "example-scoped"
        client_type      = "CLIENT"
        authorized_users = ["user@example.com"]
        group_access = {
          clone_authorized_user_groups = true
        }
        api_access = {
          all_accessible_apis = true
        }
        purge_options = {
          can_purge_by_cache_tag = false
          can_purge_by_cp_code   = true
          cp_code_access = {
            all_current_and_new_cp_codes = false
            cp_codes                     = [12345]
          }
        }
      }
    }
  }

  assert {
    condition     = length(akamai_iam_api_client.api_client) == 1
    error_message = "CP-code-scoped purge must be accepted"
  }
}

run "rejects_all_with_cp_codes" {
  command = plan

  variables {
    api_clients = {
      bad = {
        client_name      = "example-bad"
        client_type      = "CLIENT"
        authorized_users = ["user@example.com"]
        group_access = {
          clone_authorized_user_groups = true
        }
        api_access = {
          all_accessible_apis = true
        }
        purge_options = {
          can_purge_by_cache_tag = false
          can_purge_by_cp_code   = true
          cp_code_access = {
            all_current_and_new_cp_codes = true
            cp_codes                     = [12345]
          }
        }
      }
    }
  }

  expect_failures = [var.api_clients]
}

run "rejects_both_auth_forms" {
  command = plan

  variables {
    users = {
      bad = {
        first_name       = "Bad"
        last_name        = "User"
        email            = "bad@example.com"
        country          = "US"
        auth_grants      = [{ group_id = 12345 }]
        auth_grants_json = jsonencode([{ groupId = 12345, isBlocked = false }])
      }
    }
  }

  expect_failures = [var.users]
}

run "rejects_empty_auth_json" {
  command = plan

  variables {
    users = {
      bad = {
        first_name       = "Bad"
        last_name        = "User"
        email            = "bad@example.com"
        country          = "US"
        auth_grants_json = "[]"
      }
    }
  }

  expect_failures = [var.users]
}

run "rejects_invalid_auth_json" {
  command = plan

  variables {
    users = {
      bad = {
        first_name       = "Bad"
        last_name        = "User"
        email            = "bad@example.com"
        country          = "US"
        auth_grants_json = "{not json"
      }
    }
  }

  expect_failures = [var.users]
}

run "rejects_unknown_group_key" {
  command = plan

  variables {
    users = {
      bad = {
        first_name  = "Bad"
        last_name   = "User"
        email       = "bad@example.com"
        country     = "US"
        auth_grants = [{ group_key = "missing", role_id = 67890 }]
      }
    }
  }

  expect_failures = [var.users]
}

run "rejects_both_group_fields" {
  command = plan

  variables {
    groups = {
      root = {
        name            = "example-root"
        parent_group_id = 1
      }
    }
    users = {
      bad = {
        first_name  = "Bad"
        last_name   = "User"
        email       = "bad@example.com"
        country     = "US"
        auth_grants = [{ group_key = "root", group_id = 12345 }]
      }
    }
  }

  expect_failures = [var.users]
}

run "rejects_tfa_and_mfa" {
  command = plan

  variables {
    users = {
      bad = {
        first_name  = "Bad"
        last_name   = "User"
        email       = "bad@example.com"
        country     = "US"
        enable_tfa  = true
        enable_mfa  = true
        auth_grants = [{ group_id = 12345 }]
      }
    }
  }

  expect_failures = [var.users]
}

run "rejects_clone_without_groups" {
  command = plan

  variables {
    api_clients = {
      bad = {
        client_name      = "bad-client"
        client_type      = "CLIENT"
        authorized_users = ["user@example.com"]
        group_access = {
          clone_authorized_user_groups = false
          groups                       = []
        }
        api_access = {
          all_accessible_apis = false
          apis = [
            {
              api_id       = 1
              access_level = "READ-ONLY"
            }
          ]
        }
      }
    }
  }

  expect_failures = [var.api_clients]
}

run "rejects_all_accessible_without_purge_options" {
  command = plan

  variables {
    api_clients = {
      bad = {
        client_name      = "bad-client"
        client_type      = "CLIENT"
        authorized_users = ["user@example.com"]
        group_access = {
          clone_authorized_user_groups = true
          groups                       = []
        }
        api_access = {
          all_accessible_apis = true
          apis                = []
        }
      }
    }
  }

  expect_failures = [var.api_clients]
}

run "rejects_group_without_role" {
  command = plan

  variables {
    groups = {
      root = {
        name            = "example-root"
        parent_group_id = 1
      }
    }
    api_clients = {
      bad = {
        client_name      = "bad-client"
        client_type      = "CLIENT"
        authorized_users = ["user@example.com"]
        group_access = {
          clone_authorized_user_groups = false
          groups = [
            {
              group_key = "root"
            }
          ]
        }
        api_access = {
          all_accessible_apis = false
          apis = [
            {
              api_id       = 1
              access_level = "READ-ONLY"
            }
          ]
        }
      }
    }
  }

  expect_failures = [var.api_clients]
}

run "rejects_two_authorized_users" {
  command = plan

  variables {
    api_clients = {
      bad = {
        client_name      = "bad-client"
        client_type      = "CLIENT"
        authorized_users = ["one@example.com", "two@example.com"]
        group_access = {
          clone_authorized_user_groups = true
          groups                       = []
        }
        api_access = {
          all_accessible_apis = false
          apis = [
            {
              api_id       = 1
              access_level = "READ-ONLY"
            }
          ]
        }
      }
    }
  }

  expect_failures = [var.api_clients]
}

run "rejects_blocked_without_identity" {
  command = plan

  variables {
    groups = {
      root = {
        name            = "example-root"
        parent_group_id = 1
      }
    }
    blocked_user_properties = {
      bad = {
        group_key    = "root"
        property_ids = [12345]
      }
    }
  }

  expect_failures = [var.blocked_user_properties]
}
