variable "streams" {
  description = "Map of Equinix Fabric streams keyed by an arbitrary unique identifier. Each entry creates one equinix_fabric_stream; the subscriptions, alert rules and attachments below reference entries by key. A stream with attachments or subscriptions attached cannot be deleted until they are gone (Terraform handles the order through the resource references)."
  type = map(object({
    name        = string
    description = string
    type        = string # e.g. TELEMETRY_STREAM
    project = object({
      project_id = string
    })
  }))

  validation {
    condition     = alltrue([for s in var.streams : length(s.name) > 0 && length(s.description) > 0 && length(s.type) > 0])
    error_message = "name, description and type must be non-empty."
  }

  validation {
    condition     = alltrue([for s in var.streams : length(s.project.project_id) > 0])
    error_message = "project.project_id must be a non-empty Equinix IAM project id."
  }
}

variable "subscriptions" {
  description = "Map of stream subscriptions keyed by an arbitrary unique identifier (keys must not contain ':', which separates stream and subscription in the resource key). Each entry creates one equinix_fabric_stream_subscription on the referenced stream. sink.type is not a published closed set; examples in the provider docs use SPLUNK_HEC, SLACK, PAGERDUTY, DATADOG, TEAMS, SERVICENOW and WEBHOOK."
  type = map(object({
    stream_key  = string # key into var.streams
    name        = string
    description = string
    type        = optional(string, "STREAM_SUBSCRIPTION")
    enabled     = bool
    event_selector = optional(object({
      include = list(string)
      except  = optional(list(string))
    }))
    metric_selector = optional(object({
      include = list(string)
      except  = optional(list(string))
    }))
    sink = object({
      type                = string
      uri                 = optional(string)
      host                = optional(string)
      batch_enabled       = optional(bool)
      batch_size_max      = optional(number)
      batch_wait_time_max = optional(number)
      settings = optional(object({
        event_index  = optional(string)
        event_uri    = optional(string)
        format       = optional(string)
        metric_index = optional(string)
        metric_uri   = optional(string)
        source       = optional(string)
      }))
      credential = optional(object({
        type     = string
        username = optional(string)
      }))
    })
  }))

  validation {
    condition     = alltrue([for k, v in var.subscriptions : contains(keys(var.streams), v.stream_key)])
    error_message = "every subscriptions[].stream_key must be a key of var.streams."
  }

  validation {
    condition     = alltrue([for k, v in var.subscriptions : !can(regex(":", k))])
    error_message = "subscription keys must not contain ':' (it separates stream and subscription in the resource key)."
  }

  validation {
    condition     = alltrue([for k, v in var.subscriptions : length(v.name) > 0 && length(v.description) > 0])
    error_message = "name and description must be non-empty."
  }

  validation {
    condition     = alltrue([for k, v in var.subscriptions : length(v.sink.type) > 0])
    error_message = "sink.type must be non-empty."
  }
}

variable "subscription_secrets" {
  description = "Map of subscription key => sink credentials (sensitive). Keys must match var.subscriptions keys. access_token, api_key, integration_key and password fill sink.credential; application_key fills sink.settings. Never inline them in var.subscriptions — they would be written to plan output and state in plain text."
  type = map(object({
    access_token    = optional(string)
    api_key         = optional(string)
    integration_key = optional(string)
    password        = optional(string)
    application_key = optional(string)
  }))
  sensitive = true
  default   = {}

  validation {
    condition     = alltrue([for k, s in var.subscription_secrets : contains(keys(var.subscriptions), k)])
    error_message = "every subscription_secrets key must be a key of var.subscriptions."
  }

  validation {
    condition     = alltrue([for k, s in var.subscription_secrets : (s.access_token == null && s.api_key == null && s.integration_key == null && s.password == null) || var.subscriptions[k].sink.credential != null])
    error_message = "a subscription with access_token, api_key, integration_key or password in subscription_secrets must also set sink.credential."
  }
}

variable "alert_rules" {
  description = "Map of stream alert rules keyed by an arbitrary unique identifier (keys must not contain ':'). Each entry creates one equinix_fabric_stream_alert_rule on the referenced stream. Beta upstream: the schema may change ahead of general availability. detection_method thresholds are strings upstream — pass them as strings."
  type = map(object({
    stream_key  = string # key into var.streams
    name        = string
    description = string
    type        = string # e.g. METRIC_ALERT
    enabled     = optional(bool)
    metric_selector = object({
      include = list(string)
    })
    resource_selector = object({
      include = list(string)
    })
    detection_method = object({
      type               = string
      operand            = optional(string)
      window_size        = optional(string)
      warning_threshold  = optional(string)
      critical_threshold = optional(string)
    })
  }))

  validation {
    condition     = alltrue([for k, v in var.alert_rules : contains(keys(var.streams), v.stream_key)])
    error_message = "every alert_rules[].stream_key must be a key of var.streams."
  }

  validation {
    condition     = alltrue([for k, v in var.alert_rules : !can(regex(":", k))])
    error_message = "alert rule keys must not contain ':' (it separates stream and rule in the resource key)."
  }

  validation {
    condition     = alltrue([for k, v in var.alert_rules : length(v.name) > 0 && length(v.description) > 0 && length(v.type) > 0])
    error_message = "name, description and type must be non-empty."
  }

  validation {
    condition     = alltrue([for k, v in var.alert_rules : length(v.metric_selector.include) > 0 && length(v.resource_selector.include) > 0])
    error_message = "metric_selector.include and resource_selector.include must be non-empty lists."
  }

  validation {
    condition     = alltrue([for k, v in var.alert_rules : length(v.detection_method.type) > 0])
    error_message = "detection_method.type must be non-empty."
  }
}

variable "attachments" {
  description = "Map of stream attachments keyed by an arbitrary unique identifier (keys must not contain ':'). Each entry attaches one asset (connection, cloud router, network, ...) to the referenced stream. asset, asset_id and the stream are create-only: any of them changing destroys and recreates the attachment; metrics_enabled updates in place. asset_id comes from the consumer (e.g. a fabric_connection, fabric_cloud_router or fabric_network uuid)."
  type = map(object({
    stream_key      = string # key into var.streams
    asset           = string # Equinix-defined asset category (matches the product name)
    asset_id        = string # uuid of the asset being attached (consumer-side)
    metrics_enabled = optional(bool)
  }))

  validation {
    condition     = alltrue([for k, v in var.attachments : contains(keys(var.streams), v.stream_key)])
    error_message = "every attachments[].stream_key must be a key of var.streams."
  }

  validation {
    condition     = alltrue([for k, v in var.attachments : !can(regex(":", k))])
    error_message = "attachment keys must not contain ':' (it separates stream and attachment in the resource key)."
  }

  validation {
    condition     = alltrue([for k, v in var.attachments : length(v.asset) > 0 && length(v.asset_id) > 0])
    error_message = "asset and asset_id must be non-empty."
  }

  validation {
    condition     = length(distinct([for k, v in var.attachments : "${v.stream_key}/${v.asset}/${v.asset_id}"])) == length(var.attachments)
    error_message = "each (stream_key, asset, asset_id) triple must be unique — one attachment per asset per stream."
  }
}
