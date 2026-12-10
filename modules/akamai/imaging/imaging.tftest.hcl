mock_provider "akamai" {
  mock_resource "akamai_imaging_policy_set" {
    defaults = {
      id = "set-123"
    }
  }
  mock_resource "akamai_imaging_policy_image" {
    defaults = {
      id      = "set-123:.auto"
      version = 1
    }
  }
  mock_resource "akamai_imaging_policy_video" {
    defaults = {
      id      = "set-456:.auto"
      version = 1
    }
  }
}

run "wiring" {
  command = plan

  variables {
    policy_sets = {
      images = {
        contract_id = "ctr_1-AB12"
        name        = "example-images"
        region      = "US"
        type        = "IMAGE"
      }
      videos = {
        contract_id = "1-AB12"
        name        = "example-videos"
        region      = "EMEA"
        type        = "VIDEO"
      }
    }

    policies = {
      images_auto = {
        policy_set_key = "images"
        policy_id      = ".auto"
        json           = jsonencode({ output = { perceptual_quality = "mediumHigh" } })
      }
      videos_auto = {
        policy_set_key = "videos"
        policy_id      = ".auto"
        json           = jsonencode({ output = { perceptual_quality = "mediumHigh" } })
      }
    }
  }

  assert {
    condition     = length(akamai_imaging_policy_set.policy_set) == 2
    error_message = "expected two policy sets"
  }

  assert {
    condition     = length(akamai_imaging_policy_image.policy) == 1
    error_message = "expected one image policy"
  }

  assert {
    condition     = length(akamai_imaging_policy_video.policy) == 1
    error_message = "expected one video policy"
  }

  assert {
    condition     = akamai_imaging_policy_image.policy["images_auto"].contract_id == "1-AB12"
    error_message = "the ctr_ prefix must be stripped for policy resources"
  }

  assert {
    condition     = contains(keys(output.policy_ids), "images_auto") && contains(keys(output.policy_ids), "videos_auto")
    error_message = "policy_ids must be keyed like the input policies"
  }
}

run "raw_policyset" {
  command = plan

  variables {
    policies = {
      raw = {
        policyset_id = "set-999"
        contract_id  = "9-ZZ99"
        policy_id    = ".auto"
        type         = "IMAGE"
        json         = jsonencode({ output = { perceptual_quality = "mediumHigh" } })
      }
    }
  }

  assert {
    condition     = akamai_imaging_policy_image.policy["raw"].contract_id == "9-ZZ99"
    error_message = "a policy attached by raw policyset_id must keep its bare contract ID"
  }

  assert {
    condition     = akamai_imaging_policy_image.policy["raw"].policyset_id == "set-999"
    error_message = "a policy attached by raw policyset_id must use it"
  }
}

run "rejects_bad_type" {
  command = plan

  variables {
    policy_sets = {
      bad = {
        contract_id = "1-AB12"
        name        = "example"
        region      = "US"
        type        = "AUDIO"
      }
    }
  }

  expect_failures = [var.policy_sets]
}

run "rejects_contract_mismatch" {
  command = plan

  variables {
    policy_sets = {
      images = {
        contract_id = "1-AB12"
        name        = "example-images"
        region      = "US"
        type        = "IMAGE"
      }
    }
    policies = {
      bad = {
        policy_set_key = "images"
        policy_id      = ".auto"
        contract_id    = "9-ZZ99"
        json           = jsonencode({ output = {} })
      }
    }
  }

  expect_failures = [var.policies]
}

run "rejects_bad_region" {
  command = plan

  variables {
    policy_sets = {
      bad = {
        contract_id = "1-AB12"
        name        = "example"
        region      = "MARS"
        type        = "IMAGE"
      }
    }
  }

  expect_failures = [var.policy_sets]
}

run "rejects_both_attachments" {
  command = plan

  variables {
    policies = {
      bad = {
        policy_set_key = "missing"
        policyset_id   = "set-999"
        contract_id    = "1-AB12"
        policy_id      = ".auto"
        type           = "IMAGE"
        json           = jsonencode({ output = {} })
      }
    }
  }

  expect_failures = [var.policies]
}

run "rejects_type_mismatch" {
  command = plan

  variables {
    policy_sets = {
      images = {
        contract_id = "1-AB12"
        name        = "example"
        region      = "US"
        type        = "IMAGE"
      }
    }
    policies = {
      bad = {
        policy_set_key = "images"
        policy_id      = ".auto"
        type           = "VIDEO"
        json           = jsonencode({ output = {} })
      }
    }
  }

  expect_failures = [var.policies]
}

run "rejects_invalid_json" {
  command = plan

  variables {
    policies = {
      bad = {
        policyset_id = "set-999"
        contract_id  = "1-AB12"
        policy_id    = ".auto"
        type         = "IMAGE"
        json         = "[1, 2, 3]"
      }
    }
  }

  expect_failures = [var.policies]
}
