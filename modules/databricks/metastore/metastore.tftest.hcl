mock_provider "databricks" {}

run "aws_metastore_with_assignments" {
  command = plan

  variables {
    metastores = {
      "primary" = {
        name         = "primary"
        region       = "us-east-1"
        storage_root = "s3://example-uc-root/metastore"
        data_access = {
          name             = "uc-root"
          provider         = "AWS"
          aws_iam_role_arn = "arn:aws:iam::111111111111:role/uc-root"
        }
      }
    }

    assignments = {
      "ws-a" = { metastore_key = "primary", workspace_id = 1111111111111111 }
      "ws-b" = { metastore_key = "primary", workspace_id = 2222222222222222 }
    }
  }

  assert {
    condition     = length(keys(output.metastore_ids)) == 1 && length(keys(output.metastore_global_ids)) == 1
    error_message = "expected one metastore and one global ID."
  }

  assert {
    condition     = length(keys(output.assignment_ids)) == 2
    error_message = "expected two workspace assignments."
  }

  assert {
    condition     = length(keys(output.data_access_ids)) == 1 && length(keys(output.data_access_aws_external_ids)) == 1 && length(keys(output.data_access_aws_unity_catalog_iam_arns)) == 1
    error_message = "expected one AWS data access entry and its AWS wiring outputs."
  }

  assert {
    condition     = length(keys(output.data_access_azure_credential_ids)) == 0 && length(keys(output.data_access_gcp_service_account_emails)) == 0
    error_message = "Azure and GCP outputs must be empty for an AWS-only data access entry."
  }

  assert {
    condition     = length(databricks_metastore_data_access.this["primary"].aws_iam_role) == 1 && length(databricks_metastore_data_access.this["primary"].azure_managed_identity) == 0 && length(databricks_metastore_data_access.this["primary"].databricks_gcp_service_account) == 0
    error_message = "an AWS data access entry must populate only the AWS credential block."
  }
}

run "azure_metastore" {
  command = plan

  variables {
    metastores = {
      "primary" = {
        name   = "primary"
        region = "eastus"
        data_access = {
          name                      = "uc-root"
          provider                  = "AZURE"
          azure_access_connector_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-uc/providers/Microsoft.Databricks/accessConnectors/uc"
        }
      }
    }
  }

  assert {
    condition     = length(keys(output.data_access_ids)) == 1 && length(keys(output.data_access_azure_credential_ids)) == 1
    error_message = "expected one Azure data access entry and credential ID."
  }

  assert {
    condition     = length(keys(output.data_access_aws_external_ids)) == 0 && length(keys(output.data_access_gcp_service_account_emails)) == 0
    error_message = "AWS and GCP outputs must be empty for an Azure-only data access entry."
  }

  assert {
    condition     = length(databricks_metastore_data_access.this["primary"].azure_managed_identity) == 1 && length(databricks_metastore_data_access.this["primary"].aws_iam_role) == 0 && length(databricks_metastore_data_access.this["primary"].databricks_gcp_service_account) == 0
    error_message = "an Azure data access entry must populate only the Azure credential block."
  }
}

run "gcp_metastore" {
  command = plan

  variables {
    metastores = {
      "primary" = {
        name   = "primary"
        region = "us-central1"
        data_access = {
          name     = "uc-root"
          provider = "GCP"
        }
      }
    }
  }

  assert {
    condition     = length(keys(output.data_access_ids)) == 1 && length(keys(output.data_access_gcp_service_account_emails)) == 1
    error_message = "expected one GCP data access entry and service account email."
  }

  assert {
    condition     = length(keys(output.data_access_aws_external_ids)) == 0 && length(keys(output.data_access_azure_credential_ids)) == 0
    error_message = "AWS and Azure outputs must be empty for a GCP-only data access entry."
  }

  assert {
    condition     = length(databricks_metastore_data_access.this["primary"].databricks_gcp_service_account) == 1 && length(databricks_metastore_data_access.this["primary"].aws_iam_role) == 0 && length(databricks_metastore_data_access.this["primary"].azure_managed_identity) == 0
    error_message = "a GCP data access entry must populate only the GCP credential block."
  }
}

run "delta_sharing_scope_with_lifetime" {
  command = plan

  variables {
    metastores = {
      "primary" = {
        name                                              = "primary"
        delta_sharing_scope                               = "INTERNAL_AND_EXTERNAL"
        delta_sharing_recipient_token_lifetime_in_seconds = 86400
      }
    }
  }

  assert {
    condition     = length(keys(output.metastore_ids)) == 1
    error_message = "expected one metastore."
  }
}

run "rejects_blank_region" {
  command = plan

  variables {
    metastores = {
      "primary" = { name = "primary", region = " " }
    }
  }

  expect_failures = [var.metastores]
}

run "rejects_blank_map_key" {
  command = plan

  variables {
    metastores = {
      " " = { name = "primary" }
    }
  }

  expect_failures = [var.metastores]
}

run "rejects_duplicate_metastore_names" {
  command = plan

  variables {
    metastores = {
      "one" = { name = "Primary" }
      "two" = { name = "primary" }
    }
  }

  expect_failures = [var.metastores]
}

run "rejects_blank_data_access_name" {
  command = plan

  variables {
    metastores = {
      "primary" = {
        name = "primary"
        data_access = {
          name             = " "
          provider         = "AWS"
          aws_iam_role_arn = "arn:aws:iam::111111111111:role/uc-root"
        }
      }
    }
  }

  expect_failures = [var.metastores]
}

run "rejects_invalid_delta_sharing_scope" {
  command = plan

  variables {
    metastores = {
      "primary" = {
        name                                              = "primary"
        delta_sharing_scope                               = "EXTERNAL"
        delta_sharing_recipient_token_lifetime_in_seconds = 86400
      }
    }
  }

  expect_failures = [var.metastores]
}

run "rejects_scope_without_lifetime" {
  command = plan

  variables {
    metastores = {
      "primary" = {
        name                = "primary"
        delta_sharing_scope = "INTERNAL"
      }
    }
  }

  expect_failures = [var.metastores]
}

run "rejects_lifetime_without_scope" {
  command = plan

  variables {
    metastores = {
      "primary" = {
        name                                              = "primary"
        delta_sharing_recipient_token_lifetime_in_seconds = 86400
      }
    }
  }

  expect_failures = [var.metastores]
}

run "rejects_fractional_lifetime" {
  command = plan

  variables {
    metastores = {
      "primary" = {
        name                                              = "primary"
        delta_sharing_scope                               = "INTERNAL"
        delta_sharing_recipient_token_lifetime_in_seconds = 60.5
      }
    }
  }

  expect_failures = [var.metastores]
}

run "rejects_nonpositive_lifetime" {
  command = plan

  variables {
    metastores = {
      "primary" = {
        name                                              = "primary"
        delta_sharing_scope                               = "INTERNAL"
        delta_sharing_recipient_token_lifetime_in_seconds = 0
      }
    }
  }

  expect_failures = [var.metastores]
}

run "rejects_invalid_data_access_provider" {
  command = plan

  variables {
    metastores = {
      "primary" = {
        name = "primary"
        data_access = {
          name             = "uc-root"
          provider         = "AWSX"
          aws_iam_role_arn = "arn:aws:iam::111111111111:role/uc-root"
        }
      }
    }
  }

  expect_failures = [var.metastores]
}

run "rejects_aws_without_role" {
  command = plan

  variables {
    metastores = {
      "primary" = {
        name = "primary"
        data_access = {
          name     = "uc-root"
          provider = "AWS"
        }
      }
    }
  }

  expect_failures = [var.metastores]
}

run "rejects_aws_with_azure_field" {
  command = plan

  variables {
    metastores = {
      "primary" = {
        name = "primary"
        data_access = {
          name                      = "uc-root"
          provider                  = "AWS"
          aws_iam_role_arn          = "arn:aws:iam::111111111111:role/uc-root"
          azure_access_connector_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-uc/providers/Microsoft.Databricks/accessConnectors/uc"
        }
      }
    }
  }

  expect_failures = [var.metastores]
}

run "rejects_aws_with_azure_managed_identity" {
  command = plan

  variables {
    metastores = {
      "primary" = {
        name = "primary"
        data_access = {
          name                      = "uc-root"
          provider                  = "AWS"
          aws_iam_role_arn          = "arn:aws:iam::111111111111:role/uc-root"
          azure_managed_identity_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-uc/providers/Microsoft.ManagedIdentity/userAssignedIdentities/uc"
        }
      }
    }
  }

  expect_failures = [var.metastores]
}

run "rejects_azure_without_connector" {
  command = plan

  variables {
    metastores = {
      "primary" = {
        name = "primary"
        data_access = {
          name     = "uc-root"
          provider = "AZURE"
        }
      }
    }
  }

  expect_failures = [var.metastores]
}

run "rejects_azure_with_aws_field" {
  command = plan

  variables {
    metastores = {
      "primary" = {
        name = "primary"
        data_access = {
          name                      = "uc-root"
          provider                  = "AZURE"
          azure_access_connector_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-uc/providers/Microsoft.Databricks/accessConnectors/uc"
          aws_iam_role_arn          = "arn:aws:iam::111111111111:role/uc-root"
        }
      }
    }
  }

  expect_failures = [var.metastores]
}

run "rejects_gcp_with_declared_credential" {
  command = plan

  variables {
    metastores = {
      "primary" = {
        name = "primary"
        data_access = {
          name             = "uc-root"
          provider         = "GCP"
          aws_iam_role_arn = "arn:aws:iam::111111111111:role/uc-root"
        }
      }
    }
  }

  expect_failures = [var.metastores]
}

run "rejects_gcp_with_azure_connector" {
  command = plan

  variables {
    metastores = {
      "primary" = {
        name = "primary"
        data_access = {
          name                      = "uc-root"
          provider                  = "GCP"
          azure_access_connector_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-uc/providers/Microsoft.Databricks/accessConnectors/uc"
        }
      }
    }
  }

  expect_failures = [var.metastores]
}

run "rejects_gcp_with_azure_managed_identity" {
  command = plan

  variables {
    metastores = {
      "primary" = {
        name = "primary"
        data_access = {
          name                      = "uc-root"
          provider                  = "GCP"
          azure_managed_identity_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-uc/providers/Microsoft.ManagedIdentity/userAssignedIdentities/uc"
        }
      }
    }
  }

  expect_failures = [var.metastores]
}

run "rejects_blank_assignment_key" {
  command = plan

  variables {
    metastores = {
      "primary" = { name = "primary" }
    }
    assignments = {
      " " = { metastore_key = "primary", workspace_id = 123 }
    }
  }

  expect_failures = [var.assignments]
}

run "rejects_unknown_metastore_key" {
  command = plan

  variables {
    assignments = {
      "ws-a" = { metastore_key = "missing", workspace_id = 123 }
    }
  }

  expect_failures = [var.assignments]
}

run "rejects_fractional_workspace_id" {
  command = plan

  variables {
    metastores = {
      "primary" = { name = "primary" }
    }
    assignments = {
      "ws-a" = { metastore_key = "primary", workspace_id = 123.5 }
    }
  }

  expect_failures = [var.assignments]
}

run "rejects_duplicate_workspace_id" {
  command = plan

  variables {
    metastores = {
      "primary" = { name = "primary" }
    }
    assignments = {
      "ws-a" = { metastore_key = "primary", workspace_id = 123 }
      "ws-b" = { metastore_key = "primary", workspace_id = 123 }
    }
  }

  expect_failures = [var.assignments]
}

run "empty_inputs" {
  command = plan

  variables {
    metastores  = {}
    assignments = {}
  }

  assert {
    condition     = length(keys(output.metastore_ids)) == 0 && length(keys(output.assignment_ids)) == 0 && length(keys(output.data_access_ids)) == 0
    error_message = "empty inputs must plan no resources and empty outputs."
  }
}

run "omitted_inputs" {
  command = plan

  assert {
    condition     = length(keys(output.metastore_ids)) == 0 && length(keys(output.assignment_ids)) == 0 && length(keys(output.data_access_ids)) == 0
    error_message = "omitted inputs must plan no resources and empty outputs."
  }
}
