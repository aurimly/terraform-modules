mock_provider "databricks" {}

run "all_supported_types" {
  command = plan

  variables {
    grants = {
      "metastore" = {
        securable_type = "METASTORE"
        securable      = "11111111-1111-1111-1111-111111111111"
        principals     = { "uc-admins" = ["CREATE_CATALOG"] }
      }
      "catalog" = {
        securable_type = "CATALOG"
        securable      = "finance"
        principals     = { "readers" = ["USE_CATALOG", "USE_SCHEMA"] }
      }
      "schema" = {
        securable_type = "SCHEMA"
        securable      = "finance.raw"
        principals     = { "engineers" = ["USE_SCHEMA", "CREATE_TABLE"] }
      }
      "table" = {
        securable_type = "TABLE"
        securable      = "finance.raw.events"
        principals     = { "analysts" = ["SELECT"] }
      }
      "volume" = {
        securable_type = "VOLUME"
        securable      = "finance.raw.landing"
        principals     = { "engineers" = ["READ_VOLUME", "WRITE_VOLUME"] }
      }
      "external_location" = {
        securable_type = "EXTERNAL_LOCATION"
        securable      = "landing"
        principals     = { "engineers" = ["READ_FILES", "WRITE_FILES"] }
      }
      "storage_credential" = {
        securable_type = "STORAGE_CREDENTIAL"
        securable      = "uc-root"
        principals     = { "engineers" = ["CREATE_EXTERNAL_TABLE"] }
      }
      "share" = {
        securable_type = "SHARE"
        securable      = "finance_share"
        principals     = { "partner" = ["SELECT"] }
      }
      "recipient" = {
        securable_type = "RECIPIENT"
        securable      = "partner"
        principals     = { "uc-admins" = ["USE_RECIPIENT"] }
      }
      "function" = {
        securable_type = "FUNCTION"
        securable      = "finance.raw.normalize"
        principals     = { "engineers" = ["EXECUTE"] }
      }
      "model" = {
        securable_type = "MODEL"
        securable      = "finance.raw.forecast"
        principals     = { "analysts" = ["EXECUTE"] }
      }
    }
  }

  assert {
    condition     = length(keys(output.grant_ids)) == 11 && length(keys(output.grant_targets)) == 11
    error_message = "expected one grant resource for each supported securable type."
  }

  assert {
    condition = one(compact([
      databricks_grants.this["metastore"].metastore,
      databricks_grants.this["metastore"].catalog,
      databricks_grants.this["metastore"].schema,
      databricks_grants.this["metastore"].table,
      databricks_grants.this["metastore"].volume,
      databricks_grants.this["metastore"].external_location,
      databricks_grants.this["metastore"].storage_credential,
      databricks_grants.this["metastore"].share,
      databricks_grants.this["metastore"].recipient,
      databricks_grants.this["metastore"].function,
      databricks_grants.this["metastore"].model,
    ])) == "11111111-1111-1111-1111-111111111111" && databricks_grants.this["metastore"].metastore == "11111111-1111-1111-1111-111111111111"
    error_message = "metastore dispatch must populate exactly the metastore field."
  }

  assert {
    condition = one(compact([
      databricks_grants.this["catalog"].metastore,
      databricks_grants.this["catalog"].catalog,
      databricks_grants.this["catalog"].schema,
      databricks_grants.this["catalog"].table,
      databricks_grants.this["catalog"].volume,
      databricks_grants.this["catalog"].external_location,
      databricks_grants.this["catalog"].storage_credential,
      databricks_grants.this["catalog"].share,
      databricks_grants.this["catalog"].recipient,
      databricks_grants.this["catalog"].function,
      databricks_grants.this["catalog"].model,
    ])) == "finance" && databricks_grants.this["catalog"].catalog == "finance"
    error_message = "catalog dispatch must populate exactly the catalog field."
  }

  assert {
    condition = one(compact([
      databricks_grants.this["schema"].metastore,
      databricks_grants.this["schema"].catalog,
      databricks_grants.this["schema"].schema,
      databricks_grants.this["schema"].table,
      databricks_grants.this["schema"].volume,
      databricks_grants.this["schema"].external_location,
      databricks_grants.this["schema"].storage_credential,
      databricks_grants.this["schema"].share,
      databricks_grants.this["schema"].recipient,
      databricks_grants.this["schema"].function,
      databricks_grants.this["schema"].model,
    ])) == "finance.raw" && databricks_grants.this["schema"].schema == "finance.raw"
    error_message = "schema dispatch must populate exactly the schema field."
  }

  assert {
    condition = one(compact([
      databricks_grants.this["table"].metastore,
      databricks_grants.this["table"].catalog,
      databricks_grants.this["table"].schema,
      databricks_grants.this["table"].table,
      databricks_grants.this["table"].volume,
      databricks_grants.this["table"].external_location,
      databricks_grants.this["table"].storage_credential,
      databricks_grants.this["table"].share,
      databricks_grants.this["table"].recipient,
      databricks_grants.this["table"].function,
      databricks_grants.this["table"].model,
    ])) == "finance.raw.events" && databricks_grants.this["table"].table == "finance.raw.events"
    error_message = "table dispatch must populate exactly the table field."
  }

  assert {
    condition = one(compact([
      databricks_grants.this["volume"].metastore,
      databricks_grants.this["volume"].catalog,
      databricks_grants.this["volume"].schema,
      databricks_grants.this["volume"].table,
      databricks_grants.this["volume"].volume,
      databricks_grants.this["volume"].external_location,
      databricks_grants.this["volume"].storage_credential,
      databricks_grants.this["volume"].share,
      databricks_grants.this["volume"].recipient,
      databricks_grants.this["volume"].function,
      databricks_grants.this["volume"].model,
    ])) == "finance.raw.landing" && databricks_grants.this["volume"].volume == "finance.raw.landing"
    error_message = "volume dispatch must populate exactly the volume field."
  }

  assert {
    condition = one(compact([
      databricks_grants.this["external_location"].metastore,
      databricks_grants.this["external_location"].catalog,
      databricks_grants.this["external_location"].schema,
      databricks_grants.this["external_location"].table,
      databricks_grants.this["external_location"].volume,
      databricks_grants.this["external_location"].external_location,
      databricks_grants.this["external_location"].storage_credential,
      databricks_grants.this["external_location"].share,
      databricks_grants.this["external_location"].recipient,
      databricks_grants.this["external_location"].function,
      databricks_grants.this["external_location"].model,
    ])) == "landing" && databricks_grants.this["external_location"].external_location == "landing"
    error_message = "external_location dispatch must populate exactly the external_location field."
  }

  assert {
    condition = one(compact([
      databricks_grants.this["storage_credential"].metastore,
      databricks_grants.this["storage_credential"].catalog,
      databricks_grants.this["storage_credential"].schema,
      databricks_grants.this["storage_credential"].table,
      databricks_grants.this["storage_credential"].volume,
      databricks_grants.this["storage_credential"].external_location,
      databricks_grants.this["storage_credential"].storage_credential,
      databricks_grants.this["storage_credential"].share,
      databricks_grants.this["storage_credential"].recipient,
      databricks_grants.this["storage_credential"].function,
      databricks_grants.this["storage_credential"].model,
    ])) == "uc-root" && databricks_grants.this["storage_credential"].storage_credential == "uc-root"
    error_message = "storage_credential dispatch must populate exactly the storage_credential field."
  }

  assert {
    condition = one(compact([
      databricks_grants.this["share"].metastore,
      databricks_grants.this["share"].catalog,
      databricks_grants.this["share"].schema,
      databricks_grants.this["share"].table,
      databricks_grants.this["share"].volume,
      databricks_grants.this["share"].external_location,
      databricks_grants.this["share"].storage_credential,
      databricks_grants.this["share"].share,
      databricks_grants.this["share"].recipient,
      databricks_grants.this["share"].function,
      databricks_grants.this["share"].model,
    ])) == "finance_share" && databricks_grants.this["share"].share == "finance_share"
    error_message = "share dispatch must populate exactly the share field."
  }

  assert {
    condition = one(compact([
      databricks_grants.this["recipient"].metastore,
      databricks_grants.this["recipient"].catalog,
      databricks_grants.this["recipient"].schema,
      databricks_grants.this["recipient"].table,
      databricks_grants.this["recipient"].volume,
      databricks_grants.this["recipient"].external_location,
      databricks_grants.this["recipient"].storage_credential,
      databricks_grants.this["recipient"].share,
      databricks_grants.this["recipient"].recipient,
      databricks_grants.this["recipient"].function,
      databricks_grants.this["recipient"].model,
    ])) == "partner" && databricks_grants.this["recipient"].recipient == "partner"
    error_message = "recipient dispatch must populate exactly the recipient field."
  }

  assert {
    condition = one(compact([
      databricks_grants.this["function"].metastore,
      databricks_grants.this["function"].catalog,
      databricks_grants.this["function"].schema,
      databricks_grants.this["function"].table,
      databricks_grants.this["function"].volume,
      databricks_grants.this["function"].external_location,
      databricks_grants.this["function"].storage_credential,
      databricks_grants.this["function"].share,
      databricks_grants.this["function"].recipient,
      databricks_grants.this["function"].function,
      databricks_grants.this["function"].model,
    ])) == "finance.raw.normalize" && databricks_grants.this["function"].function == "finance.raw.normalize"
    error_message = "function dispatch must populate exactly the function field."
  }

  assert {
    condition = one(compact([
      databricks_grants.this["model"].metastore,
      databricks_grants.this["model"].catalog,
      databricks_grants.this["model"].schema,
      databricks_grants.this["model"].table,
      databricks_grants.this["model"].volume,
      databricks_grants.this["model"].external_location,
      databricks_grants.this["model"].storage_credential,
      databricks_grants.this["model"].share,
      databricks_grants.this["model"].recipient,
      databricks_grants.this["model"].function,
      databricks_grants.this["model"].model,
    ])) == "finance.raw.forecast" && databricks_grants.this["model"].model == "finance.raw.forecast"
    error_message = "model dispatch must populate exactly the model field."
  }

  assert {
    condition = alltrue([
      for key, expected in {
        metastore          = "metastore/11111111-1111-1111-1111-111111111111"
        catalog            = "catalog/finance"
        schema             = "schema/finance.raw"
        table              = "table/finance.raw.events"
        volume             = "volume/finance.raw.landing"
        external_location  = "external_location/landing"
        storage_credential = "storage_credential/uc-root"
        share              = "share/finance_share"
        recipient          = "recipient/partner"
        function           = "function/finance.raw.normalize"
        model              = "model/finance.raw.forecast"
      } : output.grant_import_ids[key] == expected
    ])
    error_message = "every import ID must use the lowercase provider field form."
  }

  assert {
    condition = output.grant_targets == {
      metastore          = { type = "metastore", securable = "11111111-1111-1111-1111-111111111111" }
      catalog            = { type = "catalog", securable = "finance" }
      schema             = { type = "schema", securable = "finance.raw" }
      table              = { type = "table", securable = "finance.raw.events" }
      volume             = { type = "volume", securable = "finance.raw.landing" }
      external_location  = { type = "external_location", securable = "landing" }
      storage_credential = { type = "storage_credential", securable = "uc-root" }
      share              = { type = "share", securable = "finance_share" }
      recipient          = { type = "recipient", securable = "partner" }
      function           = { type = "function", securable = "finance.raw.normalize" }
      model              = { type = "model", securable = "finance.raw.forecast" }
    }
    error_message = "grant_targets must expose the complete expected type and securable per key."
  }
}

run "case_insensitive_type" {
  command = plan

  variables {
    grants = {
      "catalog" = {
        securable_type = "CaTaLoG"
        securable      = "finance"
        principals     = { "readers" = ["USE_CATALOG"] }
      }
    }
  }

  assert {
    condition     = databricks_grants.this["catalog"].catalog == "finance" && output.grant_import_ids["catalog"] == "catalog/finance"
    error_message = "lowercase securable_type must dispatch and emit a lowercase import ID."
  }
}

run "rejects_blank_map_key" {
  command = plan

  variables {
    grants = {
      " " = {
        securable_type = "CATALOG"
        securable      = "finance"
        principals     = { "readers" = ["USE_CATALOG"] }
      }
    }
  }

  expect_failures = [var.grants]
}

run "rejects_unknown_securable_type" {
  command = plan

  variables {
    grants = {
      "catalog" = {
        securable_type = "DATABASE"
        securable      = "finance"
        principals     = { "readers" = ["USE_CATALOG"] }
      }
    }
  }

  expect_failures = [var.grants]
}

run "rejects_blank_securable" {
  command = plan

  variables {
    grants = {
      "catalog" = {
        securable_type = "CATALOG"
        securable      = " "
        principals     = { "readers" = ["USE_CATALOG"] }
      }
    }
  }

  expect_failures = [var.grants]
}

run "rejects_empty_principals" {
  command = plan

  variables {
    grants = {
      "catalog" = {
        securable_type = "CATALOG"
        securable      = "finance"
        principals     = {}
      }
    }
  }

  expect_failures = [var.grants]
}

run "rejects_empty_privileges" {
  command = plan

  variables {
    grants = {
      "catalog" = {
        securable_type = "CATALOG"
        securable      = "finance"
        principals     = { "readers" = [] }
      }
    }
  }

  expect_failures = [var.grants]
}

run "rejects_blank_privilege" {
  command = plan

  variables {
    grants = {
      "catalog" = {
        securable_type = "CATALOG"
        securable      = "finance"
        principals     = { "readers" = [" "] }
      }
    }
  }

  expect_failures = [var.grants]
}

run "rejects_normalized_duplicate_privileges" {
  command = plan

  variables {
    grants = {
      "catalog" = {
        securable_type = "CATALOG"
        securable      = "finance"
        principals     = { "readers" = ["SELECT", "select"] }
      }
    }
  }

  expect_failures = [var.grants]
}

run "rejects_principal_case_duplicates" {
  command = plan

  variables {
    grants = {
      "catalog" = {
        securable_type = "CATALOG"
        securable      = "finance"
        principals = {
          "Analysts" = ["SELECT"]
          "analysts" = ["USE_CATALOG"]
        }
      }
    }
  }

  expect_failures = [var.grants]
}

run "rejects_duplicate_target" {
  command = plan

  variables {
    grants = {
      "readers" = {
        securable_type = "CATALOG"
        securable      = "finance"
        principals     = { "readers" = ["USE_CATALOG"] }
      }
      "writers" = {
        securable_type = "CATALOG"
        securable      = "Finance"
        principals     = { "writers" = ["USE_CATALOG"] }
      }
    }
  }

  expect_failures = [var.grants]
}

run "rejects_model_function_alias_collision" {
  command = plan

  variables {
    grants = {
      "as_model" = {
        securable_type = "MODEL"
        securable      = "finance.raw.forecast"
        principals     = { "analysts" = ["EXECUTE"] }
      }
      "as_function" = {
        securable_type = "FUNCTION"
        securable      = "finance.raw.forecast"
        principals     = { "engineers" = ["EXECUTE"] }
      }
    }
  }

  expect_failures = [var.grants]
}

run "empty_inputs" {
  command = plan

  variables {
    grants = {}
  }

  assert {
    condition     = length(keys(output.grant_ids)) == 0 && length(keys(output.grant_import_ids)) == 0
    error_message = "empty inputs must plan no resources and empty outputs."
  }
}

run "omitted_inputs" {
  command = plan

  assert {
    condition     = length(keys(output.grant_ids)) == 0 && length(keys(output.grant_import_ids)) == 0
    error_message = "omitted inputs must plan no resources and empty outputs."
  }
}
