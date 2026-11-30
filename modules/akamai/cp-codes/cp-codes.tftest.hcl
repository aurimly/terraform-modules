mock_provider "akamai" {
  mock_resource "akamai_cp_code" {
    defaults = {
      id = "12345"
    }
  }
}

run "wiring" {
  command = plan

  variables {
    cp_codes = {
      "web" = {
        name        = "web.example"
        contract_id = "ctr_C-0N7RAC7"
        group_id    = "grp_12345"
        product_id  = "prd_SPM"
      }
      "media" = {
        name        = "media.example"
        contract_id = "ctr_C-0N7RAC7"
        group_id    = "grp_12345"
        product_id  = "prd_Adaptive_Media_Delivery"
      }
    }
  }

  assert {
    condition     = length(output.cp_code_ids) == 2
    error_message = "both CP codes created, keyed by map key"
  }

  assert {
    condition     = output.cp_code_ids["web"] == "12345"
    error_message = "IDs keyed by map key"
  }

  assert {
    condition     = akamai_cp_code.cp_code["web"].name == "web.example"
    error_message = "name passes through"
  }

  assert {
    condition     = akamai_cp_code.cp_code["media"].product_id == "prd_Adaptive_Media_Delivery"
    error_message = "product passes through"
  }
}

run "rejects_blank_name" {
  command = plan

  variables {
    cp_codes = {
      "bad" = {
        name        = "  "
        contract_id = "ctr_C-0N7RAC7"
        group_id    = "grp_12345"
        product_id  = "prd_SPM"
      }
    }
  }

  expect_failures = [var.cp_codes]
}
