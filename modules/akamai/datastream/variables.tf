variable "streams" {
  description = "Map of DataStream 2 streams keyed by an arbitrary unique identifier. log_type is immutable (ForceNew); every other change creates a new stream version. destination is exactly one connector object matching destination.type; contract_id and group_id are required by the API for every non-CDN log_type. Stream properties reference akamai/property outputs; the property rule tree's datastream behavior references the stream back (see the papi_json output)."
  type = map(object({
    stream_name         = string
    log_type            = optional(string, "CDN")
    active              = optional(bool, false)
    contract_id         = optional(string)
    group_id            = optional(string)
    sampling_percentage = optional(number)
    notification_emails = optional(list(string))
    collect_midgress    = optional(bool)
    dataset_fields      = optional(list(number))
    properties          = optional(list(string))
    app_sec_configs     = optional(list(number))
    service_ids         = optional(set(number))
    delivery_configuration = optional(object({
      format             = string
      field_delimiter    = optional(string)
      upload_file_prefix = optional(string)
      upload_file_suffix = optional(string)
      frequency = optional(object({
        interval_in_secs = optional(number)
      }), {})
    }))
    destination = object({
      type         = string
      display_name = string
      azure = optional(object({
        access_key     = string
        account_name   = string
        container_name = string
        path           = string
      }))
      datadog = optional(object({
        auth_token    = string
        endpoint      = string
        compress_logs = optional(bool)
        service       = optional(string)
        source        = optional(string)
        tags          = optional(string)
      }))
      dynatrace = optional(object({
        api_token           = string
        endpoint            = string
        custom_header_name  = optional(string)
        custom_header_value = optional(string)
      }))
      elasticsearch = optional(object({
        endpoint            = string
        index_name          = string
        user_name           = string
        password            = string
        ca_cert             = optional(string)
        client_cert         = optional(string)
        client_key          = optional(string)
        content_type        = optional(string)
        custom_header_name  = optional(string)
        custom_header_value = optional(string)
        tls_hostname        = optional(string)
      }))
      gcs = optional(object({
        bucket               = string
        private_key          = string
        project_id           = string
        service_account_name = string
        path                 = optional(string)
      }))
      https = optional(object({
        endpoint            = string
        authentication_type = string
        user_name           = optional(string)
        password            = optional(string)
        ca_cert             = optional(string)
        client_cert         = optional(string)
        client_key          = optional(string)
        compress_logs       = optional(bool)
        content_type        = optional(string)
        custom_header_name  = optional(string)
        custom_header_value = optional(string)
        tls_hostname        = optional(string)
      }))
      loggly = optional(object({
        auth_token          = string
        endpoint            = string
        content_type        = optional(string)
        custom_header_name  = optional(string)
        custom_header_value = optional(string)
        tags                = optional(string)
      }))
      new_relic = optional(object({
        auth_token          = string
        endpoint            = string
        content_type        = optional(string)
        custom_header_name  = optional(string)
        custom_header_value = optional(string)
      }))
      oracle = optional(object({
        access_key        = string
        secret_access_key = string
        bucket            = string
        namespace         = string
        region            = string
        path              = string
      }))
      s3 = optional(object({
        access_key        = string
        secret_access_key = string
        bucket            = string
        region            = string
        path              = string
      }))
      s3_compatible = optional(object({
        access_key        = string
        secret_access_key = string
        bucket            = string
        endpoint          = string
        region            = string
        path              = optional(string)
      }))
      splunk = optional(object({
        endpoint              = string
        event_collector_token = string
        ca_cert               = optional(string)
        client_cert           = optional(string)
        client_key            = optional(string)
        custom_header_name    = optional(string)
        custom_header_value   = optional(string)
        tls_hostname          = optional(string)
      }))
      sumologic = optional(object({
        endpoint            = string
        collector_code      = string
        compress_logs       = optional(bool)
        content_type        = optional(string)
        custom_header_name  = optional(string)
        custom_header_value = optional(string)
      }))
      trafficpeak = optional(object({
        endpoint            = string
        authentication_type = string
        user_name           = string
        password            = string
        content_type        = string
        custom_header_name  = optional(string)
        custom_header_value = optional(string)
      }))
    })
  }))

  validation {
    condition     = alltrue([for s in var.streams : contains(["CDN", "APPSEC", "ANSWERX"], s.log_type)])
    error_message = "log_type must be one of CDN (default), APPSEC or ANSWERX (case-sensitive); it is immutable after creation."
  }

  validation {
    condition = alltrue([for s in var.streams :
      (s.log_type == "CDN" && s.properties != null && s.dataset_fields != null && s.app_sec_configs == null && s.service_ids == null) ||
      (s.log_type == "APPSEC" && s.app_sec_configs != null && s.dataset_fields == null && s.properties == null && s.service_ids == null) ||
      (s.log_type == "ANSWERX" && s.dataset_fields != null && s.service_ids != null && s.properties == null && s.app_sec_configs == null)
    ])
    error_message = "log-type field matrix: CDN requires properties + dataset_fields; APPSEC requires app_sec_configs; ANSWERX requires dataset_fields + service_ids — each type forbids the other fields (app_sec_configs, dataset_fields, properties, service_ids)."
  }

  validation {
    condition = alltrue([for s in var.streams :
      s.log_type == "CDN" || (s.contract_id != null && s.group_id != null)
    ])
    error_message = "contract_id and group_id are required for every non-CDN log_type (APPSEC and ANSWERX) — the API validates them up front for non-CDN streams."
  }

  validation {
    condition     = alltrue([for s in var.streams : s.sampling_percentage == null || s.sampling_percentage >= 1 && s.sampling_percentage <= 100])
    error_message = "sampling_percentage must be between 1 and 100."
  }

  validation {
    condition = alltrue([for s in var.streams :
      s.delivery_configuration == null || contains(["STRUCTURED", "JSON"], s.delivery_configuration.format)
    ])
    error_message = "delivery_configuration.format must be STRUCTURED or JSON (case-sensitive)."
  }

  validation {
    condition = alltrue([for s in var.streams :
      s.delivery_configuration == null ||
      (s.delivery_configuration.format == "STRUCTURED" && s.delivery_configuration.field_delimiter == "SPACE") ||
      (s.delivery_configuration.format == "JSON" && s.delivery_configuration.field_delimiter == null)
    ])
    error_message = "field_delimiter is required with the value SPACE for STRUCTURED format and must be absent for JSON format."
  }

  validation {
    condition = alltrue([for s in var.streams :
      s.delivery_configuration == null || s.delivery_configuration.frequency.interval_in_secs == null || contains([30, 60], s.delivery_configuration.frequency.interval_in_secs)
    ])
    error_message = "delivery_configuration.frequency.interval_in_secs must be 30 or 60 seconds."
  }

  validation {
    condition = alltrue([for s in var.streams :
      s.delivery_configuration == null || s.delivery_configuration.upload_file_prefix == null || length(s.delivery_configuration.upload_file_prefix) <= 200
    ])
    error_message = "delivery_configuration.upload_file_prefix must be at most 200 characters."
  }

  validation {
    condition = alltrue([for s in var.streams :
      s.delivery_configuration == null || s.delivery_configuration.upload_file_suffix == null || length(s.delivery_configuration.upload_file_suffix) <= 10
    ])
    error_message = "delivery_configuration.upload_file_suffix must be at most 10 characters."
  }

  validation {
    condition = alltrue([for s in var.streams :
      contains(["azure", "datadog", "dynatrace", "elasticsearch", "gcs", "https", "loggly", "new_relic", "oracle", "s3", "s3_compatible", "splunk", "sumologic", "trafficpeak"], s.destination.type)
    ])
    error_message = "destination.type must be one of azure, datadog, dynatrace, elasticsearch, gcs, https, loggly, new_relic, oracle, s3, s3_compatible, splunk, sumologic or trafficpeak."
  }

  validation {
    condition     = alltrue([for s in var.streams : try(s.destination[s.destination.type] != null, false)])
    error_message = "destination must carry the connector object matching destination.type (e.g. type = \"s3\" requires destination.s3) — the provider accepts exactly one connector per stream."
  }

  validation {
    condition = alltrue([for s in var.streams :
      !contains(["new_relic", "elasticsearch", "trafficpeak", "dynatrace"], s.destination.type) ||
      (s.delivery_configuration != null && s.delivery_configuration.format == "JSON")
    ])
    error_message = "new_relic, elasticsearch, trafficpeak and dynatrace connectors accept JSON format only — set delivery_configuration.format = \"JSON\"."
  }
}
