mock_provider "databricks" {}

run "empty_map" {
  command = plan

  assert {
    condition     = length(output.storage_credential_ids) == 0 && length(output.storage_credential_unique_ids) == 0
    error_message = "an empty map must produce no credential outputs."
  }

  assert {
    condition     = length(output.aws_external_ids) == 0 && length(output.azure_credential_ids) == 0 && length(output.gcp_service_account_emails) == 0
    error_message = "an empty map must produce no provider-specific outputs."
  }
}

run "aws_azure_gcp_credentials" {
  command = plan

  variables {
    storage_credentials = {
      "aws-root" = {
        name             = "aws-root"
        provider         = "aws"
        aws_iam_role_arn = "arn:aws:iam::111111111111:role/example-uc-root"
        comment          = "managed by terraform"
        owner            = "account users"
        read_only        = true
        skip_validation  = true
        force_destroy    = true
        force_update     = true
        isolation_mode   = "isolation_mode_isolated"
        metastore_id     = "00000000-0000-0000-0000-000000000000"
      }
      "azure-root" = {
        name                      = "azure-root"
        provider                  = "azure"
        azure_access_connector_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/example-rg/providers/Microsoft.Databricks/accessConnectors/example-connector"
        azure_managed_identity_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/example-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/example-identity"
        isolation_mode            = "ISOLATION_MODE_OPEN"
      }
      "gcp-root" = {
        name     = "gcp-root"
        provider = "gcp"
      }
    }
  }

  assert {
    condition     = length(output.storage_credential_ids) == 3 && length(output.storage_credential_unique_ids) == 3
    error_message = "expected three storage credentials and unique-ID outputs."
  }

  assert {
    condition     = length(output.aws_external_ids) == 1 && length(output.aws_unity_catalog_iam_arns) == 1 && length(output.azure_credential_ids) == 1 && length(output.gcp_service_account_emails) == 1
    error_message = "expected one output per provider-specific map."
  }

  assert {
    condition = (
      length(databricks_storage_credential.this["aws-root"].aws_iam_role) == 1 &&
      databricks_storage_credential.this["aws-root"].aws_iam_role[0].role_arn == "arn:aws:iam::111111111111:role/example-uc-root" &&
      length(databricks_storage_credential.this["aws-root"].azure_managed_identity) == 0 &&
      length(databricks_storage_credential.this["aws-root"].databricks_gcp_service_account) == 0
    )
    error_message = "an AWS entry must populate only the aws_iam_role block."
  }

  assert {
    condition = (
      databricks_storage_credential.this["aws-root"].isolation_mode == "ISOLATION_MODE_ISOLATED" &&
      databricks_storage_credential.this["aws-root"].read_only == true &&
      databricks_storage_credential.this["aws-root"].skip_validation == true &&
      databricks_storage_credential.this["aws-root"].force_destroy == true &&
      databricks_storage_credential.this["aws-root"].force_update == true &&
      databricks_storage_credential.this["aws-root"].owner == "account users" &&
      databricks_storage_credential.this["aws-root"].metastore_id == "00000000-0000-0000-0000-000000000000"
    )
    error_message = "configured scalar fields and canonicalized isolation_mode must reach the resource."
  }

  assert {
    condition = (
      length(databricks_storage_credential.this["azure-root"].azure_managed_identity) == 1 &&
      databricks_storage_credential.this["azure-root"].azure_managed_identity[0].access_connector_id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/example-rg/providers/Microsoft.Databricks/accessConnectors/example-connector" &&
      databricks_storage_credential.this["azure-root"].azure_managed_identity[0].managed_identity_id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/example-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/example-identity" &&
      length(databricks_storage_credential.this["azure-root"].aws_iam_role) == 0 &&
      length(databricks_storage_credential.this["azure-root"].databricks_gcp_service_account) == 0
    )
    error_message = "an Azure entry must populate only the azure_managed_identity block."
  }

  assert {
    condition = (
      length(databricks_storage_credential.this["gcp-root"].databricks_gcp_service_account) == 1 &&
      length(databricks_storage_credential.this["gcp-root"].aws_iam_role) == 0 &&
      length(databricks_storage_credential.this["gcp-root"].azure_managed_identity) == 0
    )
    error_message = "a GCP entry must populate only the databricks_gcp_service_account block."
  }
}

run "azure_without_managed_identity" {
  command = plan

  variables {
    storage_credentials = {
      "azure-root" = {
        name                      = "azure-root"
        provider                  = "AZURE"
        azure_access_connector_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/example-rg/providers/Microsoft.Databricks/accessConnectors/example-connector"
      }
    }
  }

  assert {
    condition     = databricks_storage_credential.this["azure-root"].azure_managed_identity[0].managed_identity_id == null
    error_message = "managed_identity_id must remain optional."
  }
}

run "rejects_blank_map_key" {
  command = plan

  variables {
    storage_credentials = {
      " " = { name = "example", provider = "GCP" }
    }
  }

  expect_failures = [var.storage_credentials]
}

run "rejects_blank_name" {
  command = plan

  variables {
    storage_credentials = {
      "main" = { name = " ", provider = "GCP" }
    }
  }

  expect_failures = [var.storage_credentials]
}

run "rejects_duplicate_names" {
  command = plan

  variables {
    storage_credentials = {
      "first"  = { name = "Example", provider = "GCP" }
      "second" = { name = "example", provider = "GCP" }
    }
  }

  expect_failures = [var.storage_credentials]
}

run "rejects_unknown_provider" {
  command = plan

  variables {
    storage_credentials = {
      "main" = { name = "example", provider = "ORACLE" }
    }
  }

  expect_failures = [var.storage_credentials]
}

run "rejects_aws_without_role_arn" {
  command = plan

  variables {
    storage_credentials = {
      "main" = { name = "example", provider = "AWS" }
    }
  }

  expect_failures = [var.storage_credentials]
}

run "rejects_blank_aws_role_arn" {
  command = plan

  variables {
    storage_credentials = {
      "main" = {
        name             = "example"
        provider         = "AWS"
        aws_iam_role_arn = " "
      }
    }
  }

  expect_failures = [var.storage_credentials]
}

run "rejects_aws_with_azure_field" {
  command = plan

  variables {
    storage_credentials = {
      "main" = {
        name                      = "example"
        provider                  = "AWS"
        aws_iam_role_arn          = "arn:aws:iam::111111111111:role/example"
        azure_access_connector_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/example-rg/providers/Microsoft.Databricks/accessConnectors/example"
      }
    }
  }

  expect_failures = [var.storage_credentials]
}

run "rejects_azure_without_connector" {
  command = plan

  variables {
    storage_credentials = {
      "main" = {
        name     = "example"
        provider = "AZURE"
      }
    }
  }

  expect_failures = [var.storage_credentials]
}

run "rejects_azure_with_aws_field" {
  command = plan

  variables {
    storage_credentials = {
      "main" = {
        name                      = "example"
        provider                  = "AZURE"
        azure_access_connector_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/example-rg/providers/Microsoft.Databricks/accessConnectors/example"
        aws_iam_role_arn          = "arn:aws:iam::111111111111:role/example"
      }
    }
  }

  expect_failures = [var.storage_credentials]
}

run "rejects_blank_azure_managed_identity" {
  command = plan

  variables {
    storage_credentials = {
      "main" = {
        name                      = "example"
        provider                  = "AZURE"
        azure_access_connector_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/example-rg/providers/Microsoft.Databricks/accessConnectors/example"
        azure_managed_identity_id = " "
      }
    }
  }

  expect_failures = [var.storage_credentials]
}

run "rejects_gcp_with_credential_field" {
  command = plan

  variables {
    storage_credentials = {
      "main" = {
        name             = "example"
        provider         = "GCP"
        aws_iam_role_arn = "arn:aws:iam::111111111111:role/example"
      }
    }
  }

  expect_failures = [var.storage_credentials]
}

run "rejects_invalid_isolation_mode" {
  command = plan

  variables {
    storage_credentials = {
      "main" = {
        name           = "example"
        provider       = "GCP"
        isolation_mode = "ISOLATED"
      }
    }
  }

  expect_failures = [var.storage_credentials]
}

run "rejects_blank_owner" {
  command = plan

  variables {
    storage_credentials = {
      "main" = {
        name     = "example"
        provider = "GCP"
        owner    = " "
      }
    }
  }

  expect_failures = [var.storage_credentials]
}

run "rejects_blank_metastore_id" {
  command = plan

  variables {
    storage_credentials = {
      "main" = {
        name         = "example"
        provider     = "GCP"
        metastore_id = " "
      }
    }
  }

  expect_failures = [var.storage_credentials]
}
