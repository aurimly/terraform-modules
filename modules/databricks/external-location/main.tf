terraform {
  required_providers {
    databricks = {
      source  = "databricks/databricks"
      version = ">= 1.148.0"
    }
  }
}

locals {
  external_locations = {
    for key, location in var.external_locations : key => merge(location, {
      isolation_mode = location.isolation_mode != null ? upper(location.isolation_mode) : null
      encryption_details = location.encryption_details == null ? null : {
        sse_encryption_details = location.encryption_details.sse_encryption_details == null ? null : {
          algorithm       = location.encryption_details.sse_encryption_details.algorithm != null ? upper(location.encryption_details.sse_encryption_details.algorithm) : null
          aws_kms_key_arn = location.encryption_details.sse_encryption_details.aws_kms_key_arn
        }
      }
      file_event_queue = location.file_event_queue == null ? null : merge(location.file_event_queue, {
        type = lower(location.file_event_queue.type)
      })
    })
  }
}

resource "databricks_external_location" "this" {
  for_each = local.external_locations

  name               = each.value.name
  url                = each.value.url
  credential_name    = each.value.credential_name
  comment            = each.value.comment
  owner              = each.value.owner
  read_only          = each.value.read_only
  fallback           = each.value.fallback
  skip_validation    = each.value.skip_validation
  enable_file_events = each.value.enable_file_events
  force_destroy      = each.value.force_destroy
  force_update       = each.value.force_update
  isolation_mode     = each.value.isolation_mode
  metastore_id       = each.value.metastore_id

  dynamic "encryption_details" {
    for_each = each.value.encryption_details == null ? [] : [each.value.encryption_details]

    content {
      dynamic "sse_encryption_details" {
        for_each = encryption_details.value.sse_encryption_details == null ? [] : [encryption_details.value.sse_encryption_details]

        content {
          algorithm       = sse_encryption_details.value.algorithm
          aws_kms_key_arn = sse_encryption_details.value.aws_kms_key_arn
        }
      }
    }
  }

  dynamic "file_event_queue" {
    for_each = each.value.file_event_queue == null ? [] : [each.value.file_event_queue]

    content {
      dynamic "managed_pubsub" {
        for_each = file_event_queue.value.type == "managed_pubsub" ? [1] : []

        content {}
      }

      dynamic "managed_sqs" {
        for_each = file_event_queue.value.type == "managed_sqs" ? [1] : []

        content {}
      }

      dynamic "managed_aqs" {
        for_each = file_event_queue.value.type == "managed_aqs" ? [file_event_queue.value] : []

        content {
          resource_group  = managed_aqs.value.resource_group
          subscription_id = managed_aqs.value.subscription_id
        }
      }

      dynamic "provided_pubsub" {
        for_each = file_event_queue.value.type == "provided_pubsub" ? [file_event_queue.value] : []

        content {
          subscription_name = provided_pubsub.value.subscription_name
        }
      }

      dynamic "provided_aqs" {
        for_each = file_event_queue.value.type == "provided_aqs" ? [file_event_queue.value] : []

        content {
          queue_url = provided_aqs.value.queue_url
        }
      }

      dynamic "provided_sqs" {
        for_each = file_event_queue.value.type == "provided_sqs" ? [file_event_queue.value] : []

        content {
          queue_url = provided_sqs.value.queue_url
        }
      }
    }
  }
}
