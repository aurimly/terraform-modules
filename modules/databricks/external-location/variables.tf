variable "external_locations" {
  description = "Map of Unity Catalog external locations (databricks_external_location) keyed by an arbitrary stable identifier. Each entry creates one external location backed by a storage credential."
  type = map(object({
    name               = string
    url                = string
    credential_name    = string
    comment            = optional(string)
    owner              = optional(string)
    read_only          = optional(bool)
    fallback           = optional(bool)
    skip_validation    = optional(bool)
    enable_file_events = optional(bool)
    force_destroy      = optional(bool, false)
    force_update       = optional(bool, false)
    isolation_mode     = optional(string)
    metastore_id       = optional(string)
    encryption_details = optional(object({
      sse_encryption_details = optional(object({
        algorithm       = optional(string)
        aws_kms_key_arn = optional(string)
      }))
    }))
    file_event_queue = optional(object({
      type              = string
      queue_url         = optional(string)
      subscription_name = optional(string)
      resource_group    = optional(string)
      subscription_id   = optional(string)
    }))
  }))
  default = {}

  validation {
    condition     = alltrue([for k in keys(var.external_locations) : length(trimspace(k)) > 0])
    error_message = "External location map keys must be non-empty strings."
  }

  validation {
    condition     = alltrue([for l in values(var.external_locations) : length(trimspace(l.name)) > 0 && length(trimspace(l.url)) > 0 && length(trimspace(l.credential_name)) > 0])
    error_message = "Each external location must set non-empty name, url and credential_name."
  }

  validation {
    condition     = length([for l in values(var.external_locations) : lower(trimspace(l.name))]) == length(distinct([for l in values(var.external_locations) : lower(trimspace(l.name))]))
    error_message = "External location names must be unique case-insensitively; the name is the provider ID and must be unique within the metastore."
  }

  validation {
    condition = alltrue([
      for l in values(var.external_locations) :
      (l.owner == null ? true : length(trimspace(l.owner)) > 0) &&
      (l.metastore_id == null ? true : length(trimspace(l.metastore_id)) > 0) &&
      (l.isolation_mode == null ? true : contains(["ISOLATION_MODE_ISOLATED", "ISOLATION_MODE_OPEN"], upper(l.isolation_mode)))
    ])
    error_message = "owner and metastore_id must be non-blank when set; isolation_mode must be ISOLATION_MODE_ISOLATED or ISOLATION_MODE_OPEN (case-insensitive)."
  }

  validation {
    condition = alltrue([
      for l in values(var.external_locations) :
      l.encryption_details == null ? true : (
        l.encryption_details.sse_encryption_details == null ? false : (
          (
            l.encryption_details.sse_encryption_details.algorithm == null ? true :
            contains(["AWS_SSE_S3", "AWS_SSE_KMS"], upper(l.encryption_details.sse_encryption_details.algorithm))
          ) &&
          (
            l.encryption_details.sse_encryption_details.aws_kms_key_arn == null ? true : (
              length(trimspace(l.encryption_details.sse_encryption_details.aws_kms_key_arn)) > 0 &&
              (
                l.encryption_details.sse_encryption_details.algorithm == null ? false :
                upper(l.encryption_details.sse_encryption_details.algorithm) == "AWS_SSE_KMS"
              )
            )
          )
        )
      )
    ])
    error_message = "encryption_details requires sse_encryption_details; algorithm must be AWS_SSE_S3 or AWS_SSE_KMS (case-insensitive) when set; aws_kms_key_arn must be non-blank and is only valid with algorithm = AWS_SSE_KMS."
  }

  validation {
    condition = alltrue([
      for l in values(var.external_locations) :
      l.file_event_queue == null ? true : (
        l.file_event_queue.type == null ? false : (
          lower(l.file_event_queue.type) == "managed_pubsub" ? (
            l.file_event_queue.queue_url == null &&
            l.file_event_queue.subscription_name == null &&
            l.file_event_queue.resource_group == null &&
            l.file_event_queue.subscription_id == null
            ) : (
            lower(l.file_event_queue.type) == "managed_sqs" ? (
              l.file_event_queue.queue_url == null &&
              l.file_event_queue.subscription_name == null &&
              l.file_event_queue.resource_group == null &&
              l.file_event_queue.subscription_id == null
              ) : (
              lower(l.file_event_queue.type) == "managed_aqs" ? (
                (l.file_event_queue.resource_group == null ? false : length(trimspace(l.file_event_queue.resource_group)) > 0) &&
                (l.file_event_queue.subscription_id == null ? false : length(trimspace(l.file_event_queue.subscription_id)) > 0) &&
                l.file_event_queue.queue_url == null &&
                l.file_event_queue.subscription_name == null
                ) : (
                lower(l.file_event_queue.type) == "provided_pubsub" ? (
                  (l.file_event_queue.subscription_name == null ? false : length(trimspace(l.file_event_queue.subscription_name)) > 0) &&
                  l.file_event_queue.queue_url == null &&
                  l.file_event_queue.resource_group == null &&
                  l.file_event_queue.subscription_id == null
                  ) : (
                  lower(l.file_event_queue.type) == "provided_aqs" ? (
                    (l.file_event_queue.queue_url == null ? false : length(trimspace(l.file_event_queue.queue_url)) > 0) &&
                    l.file_event_queue.subscription_name == null &&
                    l.file_event_queue.resource_group == null &&
                    l.file_event_queue.subscription_id == null
                    ) : (
                    lower(l.file_event_queue.type) == "provided_sqs" ? (
                      (l.file_event_queue.queue_url == null ? false : length(trimspace(l.file_event_queue.queue_url)) > 0) &&
                      l.file_event_queue.subscription_name == null &&
                      l.file_event_queue.resource_group == null &&
                      l.file_event_queue.subscription_id == null
                    ) : false
                  )
                )
              )
            )
          )
        )
      )
    ])
    error_message = "file_event_queue.type must be managed_pubsub, managed_sqs, managed_aqs, provided_pubsub, provided_aqs or provided_sqs (case-insensitive). managed_aqs requires resource_group and subscription_id; provided_pubsub requires subscription_name; provided_aqs and provided_sqs require queue_url; fields not valid for the selected type must be absent."
  }

  validation {
    condition = alltrue([
      for l in values(var.external_locations) :
      l.enable_file_events == null ? l.file_event_queue == null : (
        l.enable_file_events ? l.file_event_queue != null : l.file_event_queue == null
      )
    ])
    error_message = "file_event_queue requires enable_file_events = true and enable_file_events = true requires file_event_queue. Omit both to preserve the workspace default (events may be enabled by the workspace without a queue), or set enable_file_events = false explicitly to disable managed file events."
  }
}
