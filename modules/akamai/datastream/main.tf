terraform {
  required_providers {
    akamai = {
      source  = "akamai/akamai"
      version = ">= 12.0.0"
    }
  }
}

resource "akamai_datastream" "stream" {
  for_each = var.streams

  stream_name         = each.value.stream_name
  log_type            = each.value.log_type
  active              = each.value.active
  contract_id         = each.value.contract_id
  group_id            = each.value.group_id
  sampling_percentage = each.value.sampling_percentage
  notification_emails = each.value.notification_emails
  collect_midgress    = each.value.collect_midgress
  dataset_fields      = each.value.dataset_fields
  properties          = each.value.properties
  app_sec_configs     = each.value.app_sec_configs
  service_ids         = each.value.service_ids

  dynamic "delivery_configuration" {
    for_each = each.value.delivery_configuration != null ? [each.value.delivery_configuration] : []
    content {
      format             = delivery_configuration.value.format
      field_delimiter    = delivery_configuration.value.field_delimiter
      upload_file_prefix = delivery_configuration.value.upload_file_prefix
      upload_file_suffix = delivery_configuration.value.upload_file_suffix

      dynamic "frequency" {
        for_each = delivery_configuration.value.frequency.interval_in_secs != null ? [1] : []
        content {
          interval_in_secs = delivery_configuration.value.frequency.interval_in_secs
        }
      }
    }
  }

  dynamic "azure_connector" {
    for_each = each.value.destination.type == "azure" ? [each.value.destination.azure] : []
    content {
      display_name   = each.value.destination.display_name
      access_key     = azure_connector.value.access_key
      account_name   = azure_connector.value.account_name
      container_name = azure_connector.value.container_name
      path           = azure_connector.value.path
    }
  }

  dynamic "datadog_connector" {
    for_each = each.value.destination.type == "datadog" ? [each.value.destination.datadog] : []
    content {
      display_name  = each.value.destination.display_name
      auth_token    = datadog_connector.value.auth_token
      endpoint      = datadog_connector.value.endpoint
      compress_logs = datadog_connector.value.compress_logs
      service       = datadog_connector.value.service
      source        = datadog_connector.value.source
      tags          = datadog_connector.value.tags
    }
  }

  dynamic "dynatrace_connector" {
    for_each = each.value.destination.type == "dynatrace" ? [each.value.destination.dynatrace] : []
    content {
      display_name        = each.value.destination.display_name
      api_token           = dynatrace_connector.value.api_token
      endpoint            = dynatrace_connector.value.endpoint
      custom_header_name  = dynatrace_connector.value.custom_header_name
      custom_header_value = dynatrace_connector.value.custom_header_value
    }
  }

  dynamic "elasticsearch_connector" {
    for_each = each.value.destination.type == "elasticsearch" ? [each.value.destination.elasticsearch] : []
    content {
      display_name        = each.value.destination.display_name
      endpoint            = elasticsearch_connector.value.endpoint
      index_name          = elasticsearch_connector.value.index_name
      user_name           = elasticsearch_connector.value.user_name
      password            = elasticsearch_connector.value.password
      ca_cert             = elasticsearch_connector.value.ca_cert
      client_cert         = elasticsearch_connector.value.client_cert
      client_key          = elasticsearch_connector.value.client_key
      content_type        = elasticsearch_connector.value.content_type
      custom_header_name  = elasticsearch_connector.value.custom_header_name
      custom_header_value = elasticsearch_connector.value.custom_header_value
      tls_hostname        = elasticsearch_connector.value.tls_hostname
    }
  }

  dynamic "gcs_connector" {
    for_each = each.value.destination.type == "gcs" ? [each.value.destination.gcs] : []
    content {
      display_name         = each.value.destination.display_name
      bucket               = gcs_connector.value.bucket
      private_key          = gcs_connector.value.private_key
      project_id           = gcs_connector.value.project_id
      service_account_name = gcs_connector.value.service_account_name
      path                 = gcs_connector.value.path
    }
  }

  dynamic "https_connector" {
    for_each = each.value.destination.type == "https" ? [each.value.destination.https] : []
    content {
      display_name        = each.value.destination.display_name
      endpoint            = https_connector.value.endpoint
      authentication_type = https_connector.value.authentication_type
      user_name           = https_connector.value.user_name
      password            = https_connector.value.password
      ca_cert             = https_connector.value.ca_cert
      client_cert         = https_connector.value.client_cert
      client_key          = https_connector.value.client_key
      compress_logs       = https_connector.value.compress_logs
      content_type        = https_connector.value.content_type
      custom_header_name  = https_connector.value.custom_header_name
      custom_header_value = https_connector.value.custom_header_value
      tls_hostname        = https_connector.value.tls_hostname
    }
  }

  dynamic "loggly_connector" {
    for_each = each.value.destination.type == "loggly" ? [each.value.destination.loggly] : []
    content {
      display_name        = each.value.destination.display_name
      auth_token          = loggly_connector.value.auth_token
      endpoint            = loggly_connector.value.endpoint
      content_type        = loggly_connector.value.content_type
      custom_header_name  = loggly_connector.value.custom_header_name
      custom_header_value = loggly_connector.value.custom_header_value
      tags                = loggly_connector.value.tags
    }
  }

  dynamic "new_relic_connector" {
    for_each = each.value.destination.type == "new_relic" ? [each.value.destination.new_relic] : []
    content {
      display_name        = each.value.destination.display_name
      auth_token          = new_relic_connector.value.auth_token
      endpoint            = new_relic_connector.value.endpoint
      content_type        = new_relic_connector.value.content_type
      custom_header_name  = new_relic_connector.value.custom_header_name
      custom_header_value = new_relic_connector.value.custom_header_value
    }
  }

  dynamic "oracle_connector" {
    for_each = each.value.destination.type == "oracle" ? [each.value.destination.oracle] : []
    content {
      display_name      = each.value.destination.display_name
      access_key        = oracle_connector.value.access_key
      secret_access_key = oracle_connector.value.secret_access_key
      bucket            = oracle_connector.value.bucket
      namespace         = oracle_connector.value.namespace
      region            = oracle_connector.value.region
      path              = oracle_connector.value.path
    }
  }

  dynamic "s3_connector" {
    for_each = each.value.destination.type == "s3" ? [each.value.destination.s3] : []
    content {
      display_name      = each.value.destination.display_name
      access_key        = s3_connector.value.access_key
      secret_access_key = s3_connector.value.secret_access_key
      bucket            = s3_connector.value.bucket
      region            = s3_connector.value.region
      path              = s3_connector.value.path
    }
  }

  dynamic "s3_compatible_connector" {
    for_each = each.value.destination.type == "s3_compatible" ? [each.value.destination.s3_compatible] : []
    content {
      display_name      = each.value.destination.display_name
      access_key        = s3_compatible_connector.value.access_key
      secret_access_key = s3_compatible_connector.value.secret_access_key
      bucket            = s3_compatible_connector.value.bucket
      endpoint          = s3_compatible_connector.value.endpoint
      region            = s3_compatible_connector.value.region
      path              = s3_compatible_connector.value.path
    }
  }

  dynamic "splunk_connector" {
    for_each = each.value.destination.type == "splunk" ? [each.value.destination.splunk] : []
    content {
      display_name          = each.value.destination.display_name
      endpoint              = splunk_connector.value.endpoint
      event_collector_token = splunk_connector.value.event_collector_token
      ca_cert               = splunk_connector.value.ca_cert
      client_cert           = splunk_connector.value.client_cert
      client_key            = splunk_connector.value.client_key
      custom_header_name    = splunk_connector.value.custom_header_name
      custom_header_value   = splunk_connector.value.custom_header_value
      tls_hostname          = splunk_connector.value.tls_hostname
    }
  }

  dynamic "sumologic_connector" {
    for_each = each.value.destination.type == "sumologic" ? [each.value.destination.sumologic] : []
    content {
      display_name        = each.value.destination.display_name
      endpoint            = sumologic_connector.value.endpoint
      collector_code      = sumologic_connector.value.collector_code
      compress_logs       = sumologic_connector.value.compress_logs
      content_type        = sumologic_connector.value.content_type
      custom_header_name  = sumologic_connector.value.custom_header_name
      custom_header_value = sumologic_connector.value.custom_header_value
    }
  }

  dynamic "trafficpeak_connector" {
    for_each = each.value.destination.type == "trafficpeak" ? [each.value.destination.trafficpeak] : []
    content {
      display_name        = each.value.destination.display_name
      endpoint            = trafficpeak_connector.value.endpoint
      authentication_type = trafficpeak_connector.value.authentication_type
      user_name           = trafficpeak_connector.value.user_name
      password            = trafficpeak_connector.value.password
      content_type        = trafficpeak_connector.value.content_type
      custom_header_name  = trafficpeak_connector.value.custom_header_name
      custom_header_value = trafficpeak_connector.value.custom_header_value
    }
  }
}
