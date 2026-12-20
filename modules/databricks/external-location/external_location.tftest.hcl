mock_provider "databricks" {}

run "empty_map" {
  command = plan

  assert {
    condition     = length(output.external_location_ids) == 0 && length(output.external_location_credential_ids) == 0 && length(output.effective_enable_file_events) == 0
    error_message = "an empty map must produce no outputs."
  }
}

run "minimal_and_flags" {
  command = plan

  variables {
    external_locations = {
      "minimal" = {
        name            = "example-minimal"
        url             = "s3://example-bucket/path"
        credential_name = "example-credential"
      }
      "configured" = {
        name            = "example-configured"
        url             = "abfss://example@example.dfs.core.windows.net/path"
        credential_name = "example-azure-credential"
        comment         = "managed by terraform"
        owner           = "account users"
        read_only       = true
        fallback        = true
        skip_validation = true
        force_destroy   = true
        force_update    = true
        isolation_mode  = "isolation_mode_isolated"
        metastore_id    = "00000000-0000-0000-0000-000000000000"
      }
    }
  }

  assert {
    condition     = length(output.external_location_ids) == 2 && length(output.external_location_credential_ids) == 2
    error_message = "expected two external locations and credential-ID outputs."
  }

  assert {
    condition = (
      databricks_external_location.this["minimal"].enable_file_events == null &&
      length(databricks_external_location.this["minimal"].encryption_details) == 0 &&
      length(databricks_external_location.this["minimal"].file_event_queue) == 0
    )
    error_message = "a minimal entry must leave optional blocks unset and enable_file_events null."
  }

  assert {
    condition = (
      databricks_external_location.this["configured"].isolation_mode == "ISOLATION_MODE_ISOLATED" &&
      databricks_external_location.this["configured"].owner == "account users" &&
      databricks_external_location.this["configured"].read_only == true &&
      databricks_external_location.this["configured"].fallback == true &&
      databricks_external_location.this["configured"].skip_validation == true &&
      databricks_external_location.this["configured"].force_destroy == true &&
      databricks_external_location.this["configured"].force_update == true &&
      databricks_external_location.this["configured"].metastore_id == "00000000-0000-0000-0000-000000000000" &&
      databricks_external_location.this["configured"].comment == "managed by terraform"
    )
    error_message = "configured scalar fields and canonicalized isolation_mode must reach the resource."
  }
}

run "explicit_false_enable_file_events" {
  command = plan

  variables {
    external_locations = {
      "main" = {
        name               = "example"
        url                = "s3://example-bucket/path"
        credential_name    = "example-credential"
        enable_file_events = false
      }
    }
  }

  assert {
    condition     = databricks_external_location.this["main"].enable_file_events == false && length(databricks_external_location.this["main"].file_event_queue) == 0
    error_message = "explicit enable_file_events = false must be accepted without a queue."
  }
}

run "file_event_queue_types" {
  command = plan

  variables {
    external_locations = {
      "managed-pubsub" = {
        name               = "managed-pubsub"
        url                = "gs://example-bucket/pubsub"
        credential_name    = "example-credential"
        enable_file_events = true
        file_event_queue   = { type = "managed_pubsub" }
      }
      "managed-sqs" = {
        name               = "managed-sqs"
        url                = "s3://example-bucket/sqs"
        credential_name    = "example-credential"
        enable_file_events = true
        file_event_queue   = { type = "managed_sqs" }
      }
      "managed-aqs" = {
        name               = "managed-aqs"
        url                = "abfss://example@example.dfs.core.windows.net/aqs"
        credential_name    = "example-credential"
        enable_file_events = true
        file_event_queue = {
          type            = "MANAGED_AQS"
          resource_group  = "example-rg"
          subscription_id = "00000000-0000-0000-0000-000000000000"
        }
      }
      "provided-pubsub" = {
        name               = "provided-pubsub"
        url                = "gs://example-bucket/provided-pubsub"
        credential_name    = "example-credential"
        enable_file_events = true
        file_event_queue = {
          type              = "provided_pubsub"
          subscription_name = "projects/example/subscriptions/example"
        }
      }
      "provided-aqs" = {
        name               = "provided-aqs"
        url                = "abfss://example@example.dfs.core.windows.net/provided-aqs"
        credential_name    = "example-credential"
        enable_file_events = true
        file_event_queue = {
          type      = "provided_aqs"
          queue_url = "https://example.queue.core.windows.net/example"
        }
      }
      "provided-sqs" = {
        name               = "provided-sqs"
        url                = "s3://example-bucket/provided-sqs"
        credential_name    = "example-credential"
        enable_file_events = true
        file_event_queue = {
          type      = "provided_sqs"
          queue_url = "https://sqs.us-east-1.amazonaws.com/111111111111/example"
        }
      }
    }
  }

  assert {
    condition     = length(output.external_location_ids) == 6
    error_message = "expected six external locations."
  }

  assert {
    condition = (
      length(databricks_external_location.this["managed-pubsub"].file_event_queue[0].managed_pubsub) == 1 &&
      length(databricks_external_location.this["managed-pubsub"].file_event_queue[0].managed_sqs) == 0 &&
      length(databricks_external_location.this["managed-pubsub"].file_event_queue[0].managed_aqs) == 0 &&
      length(databricks_external_location.this["managed-pubsub"].file_event_queue[0].provided_pubsub) == 0 &&
      length(databricks_external_location.this["managed-pubsub"].file_event_queue[0].provided_aqs) == 0 &&
      length(databricks_external_location.this["managed-pubsub"].file_event_queue[0].provided_sqs) == 0
    )
    error_message = "managed_pubsub must populate only its matching queue block."
  }

  assert {
    condition = (
      length(databricks_external_location.this["managed-sqs"].file_event_queue[0].managed_sqs) == 1 &&
      length(databricks_external_location.this["managed-sqs"].file_event_queue[0].managed_pubsub) == 0
    )
    error_message = "managed_sqs must populate only its matching queue block."
  }

  assert {
    condition = (
      length(databricks_external_location.this["managed-aqs"].file_event_queue[0].managed_aqs) == 1 &&
      databricks_external_location.this["managed-aqs"].file_event_queue[0].managed_aqs[0].resource_group == "example-rg" &&
      databricks_external_location.this["managed-aqs"].file_event_queue[0].managed_aqs[0].subscription_id == "00000000-0000-0000-0000-000000000000"
    )
    error_message = "managed_aqs must pass its required Azure fields."
  }

  assert {
    condition = (
      length(databricks_external_location.this["provided-pubsub"].file_event_queue[0].provided_pubsub) == 1 &&
      databricks_external_location.this["provided-pubsub"].file_event_queue[0].provided_pubsub[0].subscription_name == "projects/example/subscriptions/example" &&
      length(databricks_external_location.this["provided-pubsub"].file_event_queue[0].provided_aqs) == 0
    )
    error_message = "provided_pubsub must pass subscription_name and populate only its block."
  }

  assert {
    condition = (
      length(databricks_external_location.this["provided-aqs"].file_event_queue[0].provided_aqs) == 1 &&
      databricks_external_location.this["provided-aqs"].file_event_queue[0].provided_aqs[0].queue_url == "https://example.queue.core.windows.net/example"
    )
    error_message = "provided_aqs must pass queue_url."
  }

  assert {
    condition = (
      length(databricks_external_location.this["provided-sqs"].file_event_queue[0].provided_sqs) == 1 &&
      databricks_external_location.this["provided-sqs"].file_event_queue[0].provided_sqs[0].queue_url == "https://sqs.us-east-1.amazonaws.com/111111111111/example" &&
      length(databricks_external_location.this["provided-sqs"].file_event_queue[0].provided_pubsub) == 0
    )
    error_message = "provided_sqs must pass queue_url and populate only its block."
  }
}

run "encryption_details" {
  command = plan

  variables {
    external_locations = {
      "sse-s3" = {
        name               = "sse-s3"
        url                = "s3://example-bucket/sse-s3"
        credential_name    = "example-credential"
        encryption_details = { sse_encryption_details = { algorithm = "aws_sse_s3" } }
      }
      "sse-kms" = {
        name            = "sse-kms"
        url             = "s3://example-bucket/sse-kms"
        credential_name = "example-credential"
        encryption_details = {
          sse_encryption_details = {
            algorithm       = "aws_sse_kms"
            aws_kms_key_arn = "arn:aws:kms:us-east-1:111111111111:key/example"
          }
        }
      }
    }
  }

  assert {
    condition = (
      length(databricks_external_location.this["sse-s3"].encryption_details[0].sse_encryption_details) == 1 &&
      databricks_external_location.this["sse-s3"].encryption_details[0].sse_encryption_details[0].algorithm == "AWS_SSE_S3" &&
      databricks_external_location.this["sse-s3"].encryption_details[0].sse_encryption_details[0].aws_kms_key_arn == null
    )
    error_message = "SSE-S3 must canonicalize the algorithm and leave the KMS ARN unset."
  }

  assert {
    condition = (
      databricks_external_location.this["sse-kms"].encryption_details[0].sse_encryption_details[0].algorithm == "AWS_SSE_KMS" &&
      databricks_external_location.this["sse-kms"].encryption_details[0].sse_encryption_details[0].aws_kms_key_arn == "arn:aws:kms:us-east-1:111111111111:key/example"
    )
    error_message = "SSE-KMS must canonicalize the algorithm and pass the KMS key ARN."
  }
}

run "rejects_blank_map_key" {
  command = plan

  variables {
    external_locations = {
      " " = { name = "example", url = "s3://example-bucket/path", credential_name = "example-credential" }
    }
  }

  expect_failures = [var.external_locations]
}

run "rejects_blank_name" {
  command = plan

  variables {
    external_locations = {
      "main" = { name = " ", url = "s3://example-bucket/path", credential_name = "example-credential" }
    }
  }

  expect_failures = [var.external_locations]
}

run "rejects_blank_url" {
  command = plan

  variables {
    external_locations = {
      "main" = { name = "example", url = " ", credential_name = "example-credential" }
    }
  }

  expect_failures = [var.external_locations]
}

run "rejects_blank_credential_name" {
  command = plan

  variables {
    external_locations = {
      "main" = { name = "example", url = "s3://example-bucket/path", credential_name = " " }
    }
  }

  expect_failures = [var.external_locations]
}

run "rejects_duplicate_names" {
  command = plan

  variables {
    external_locations = {
      "first"  = { name = "Example", url = "s3://example-bucket/first", credential_name = "example-credential" }
      "second" = { name = "example", url = "s3://example-bucket/second", credential_name = "example-credential" }
    }
  }

  expect_failures = [var.external_locations]
}

run "rejects_invalid_isolation_mode" {
  command = plan

  variables {
    external_locations = {
      "main" = {
        name            = "example"
        url             = "s3://example-bucket/path"
        credential_name = "example-credential"
        isolation_mode  = "ISOLATED"
      }
    }
  }

  expect_failures = [var.external_locations]
}

run "rejects_blank_owner" {
  command = plan

  variables {
    external_locations = {
      "main" = { name = "example", url = "s3://example-bucket/path", credential_name = "example-credential", owner = " " }
    }
  }

  expect_failures = [var.external_locations]
}

run "rejects_blank_metastore_id" {
  command = plan

  variables {
    external_locations = {
      "main" = { name = "example", url = "s3://example-bucket/path", credential_name = "example-credential", metastore_id = " " }
    }
  }

  expect_failures = [var.external_locations]
}

run "rejects_queue_without_enable_file_events" {
  command = plan

  variables {
    external_locations = {
      "main" = {
        name             = "example"
        url              = "s3://example-bucket/path"
        credential_name  = "example-credential"
        file_event_queue = { type = "managed_sqs" }
      }
    }
  }

  expect_failures = [var.external_locations]
}

run "rejects_queue_with_enable_file_events_false" {
  command = plan

  variables {
    external_locations = {
      "main" = {
        name               = "example"
        url                = "s3://example-bucket/path"
        credential_name    = "example-credential"
        enable_file_events = false
        file_event_queue   = { type = "managed_sqs" }
      }
    }
  }

  expect_failures = [var.external_locations]
}

run "rejects_enable_file_events_without_queue" {
  command = plan

  variables {
    external_locations = {
      "main" = {
        name               = "example"
        url                = "s3://example-bucket/path"
        credential_name    = "example-credential"
        enable_file_events = true
      }
    }
  }

  expect_failures = [var.external_locations]
}

run "rejects_invalid_queue_type" {
  command = plan

  variables {
    external_locations = {
      "main" = {
        name               = "example"
        url                = "s3://example-bucket/path"
        credential_name    = "example-credential"
        enable_file_events = true
        file_event_queue   = { type = "managed_kafka" }
      }
    }
  }

  expect_failures = [var.external_locations]
}

run "rejects_managed_aqs_missing_subscription" {
  command = plan

  variables {
    external_locations = {
      "main" = {
        name               = "example"
        url                = "s3://example-bucket/path"
        credential_name    = "example-credential"
        enable_file_events = true
        file_event_queue   = { type = "managed_aqs", resource_group = "example-rg" }
      }
    }
  }

  expect_failures = [var.external_locations]
}

run "rejects_managed_aqs_extra_queue_url" {
  command = plan

  variables {
    external_locations = {
      "main" = {
        name               = "example"
        url                = "s3://example-bucket/path"
        credential_name    = "example-credential"
        enable_file_events = true
        file_event_queue = {
          type            = "managed_aqs"
          resource_group  = "example-rg"
          subscription_id = "00000000-0000-0000-0000-000000000000"
          queue_url       = "https://example.queue.core.windows.net/example"
        }
      }
    }
  }

  expect_failures = [var.external_locations]
}

run "rejects_blank_managed_aqs_resource_group" {
  command = plan

  variables {
    external_locations = {
      "main" = {
        name               = "example"
        url                = "s3://example-bucket/path"
        credential_name    = "example-credential"
        enable_file_events = true
        file_event_queue = {
          type            = "managed_aqs"
          resource_group  = " "
          subscription_id = "00000000-0000-0000-0000-000000000000"
        }
      }
    }
  }

  expect_failures = [var.external_locations]
}

run "rejects_blank_provided_aqs_queue_url" {
  command = plan

  variables {
    external_locations = {
      "main" = {
        name               = "example"
        url                = "s3://example-bucket/path"
        credential_name    = "example-credential"
        enable_file_events = true
        file_event_queue   = { type = "provided_aqs", queue_url = " " }
      }
    }
  }

  expect_failures = [var.external_locations]
}

run "rejects_provided_pubsub_missing_subscription" {
  command = plan

  variables {
    external_locations = {
      "main" = {
        name               = "example"
        url                = "s3://example-bucket/path"
        credential_name    = "example-credential"
        enable_file_events = true
        file_event_queue   = { type = "provided_pubsub" }
      }
    }
  }

  expect_failures = [var.external_locations]
}

run "rejects_provided_sqs_extra_field" {
  command = plan

  variables {
    external_locations = {
      "main" = {
        name               = "example"
        url                = "s3://example-bucket/path"
        credential_name    = "example-credential"
        enable_file_events = true
        file_event_queue = {
          type            = "provided_sqs"
          queue_url       = "https://sqs.us-east-1.amazonaws.com/111111111111/example"
          subscription_id = "00000000-0000-0000-0000-000000000000"
        }
      }
    }
  }

  expect_failures = [var.external_locations]
}

run "rejects_managed_pubsub_with_field" {
  command = plan

  variables {
    external_locations = {
      "main" = {
        name               = "example"
        url                = "s3://example-bucket/path"
        credential_name    = "example-credential"
        enable_file_events = true
        file_event_queue   = { type = "managed_pubsub", resource_group = "example-rg" }
      }
    }
  }

  expect_failures = [var.external_locations]
}

run "rejects_encryption_details_without_sse" {
  command = plan

  variables {
    external_locations = {
      "main" = {
        name               = "example"
        url                = "s3://example-bucket/path"
        credential_name    = "example-credential"
        encryption_details = {}
      }
    }
  }

  expect_failures = [var.external_locations]
}

run "rejects_invalid_encryption_algorithm" {
  command = plan

  variables {
    external_locations = {
      "main" = {
        name               = "example"
        url                = "s3://example-bucket/path"
        credential_name    = "example-credential"
        encryption_details = { sse_encryption_details = { algorithm = "AES256" } }
      }
    }
  }

  expect_failures = [var.external_locations]
}

run "rejects_kms_arn_with_sse_s3" {
  command = plan

  variables {
    external_locations = {
      "main" = {
        name            = "example"
        url             = "s3://example-bucket/path"
        credential_name = "example-credential"
        encryption_details = {
          sse_encryption_details = {
            algorithm       = "AWS_SSE_S3"
            aws_kms_key_arn = "arn:aws:kms:us-east-1:111111111111:key/example"
          }
        }
      }
    }
  }

  expect_failures = [var.external_locations]
}

run "rejects_blank_kms_arn" {
  command = plan

  variables {
    external_locations = {
      "main" = {
        name            = "example"
        url             = "s3://example-bucket/path"
        credential_name = "example-credential"
        encryption_details = {
          sse_encryption_details = {
            algorithm       = "AWS_SSE_KMS"
            aws_kms_key_arn = " "
          }
        }
      }
    }
  }

  expect_failures = [var.external_locations]
}
