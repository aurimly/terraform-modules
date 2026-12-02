variable "apis" {
  description = "Map of API Gateway REST APIs (v1) keyed by an arbitrary identifier. Each entry creates one aws_api_gateway_rest_api with its nested resources, models, validators, authorizers, methods (each with an optional integration, method responses and integration responses), one optional stage with a managed deployment."
  type = map(object({
    name                         = string
    description                  = optional(string)
    api_key_source               = optional(string)
    endpoint_types               = optional(list(string), ["REGIONAL"])
    vpc_endpoint_ids             = optional(list(string))
    disable_execute_api_endpoint = optional(bool, false)
    resources = optional(map(object({
      path_part  = string
      parent_key = optional(string)
    })), {})
    models = optional(map(object({
      content_type = string
      schema       = string
    })), {})
    validators = optional(map(object({
      name                        = string
      validate_request_body       = optional(bool)
      validate_request_parameters = optional(bool)
    })), {})
    authorizers = optional(map(object({
      name                             = string
      type                             = optional(string, "TOKEN")
      authorizer_uri                   = string
      identity_source                  = optional(string)
      authorizer_credentials           = optional(string)
      authorizer_result_ttl_in_seconds = optional(number, 300)
      identity_validation_expression   = optional(string)
    })), {})
    methods = optional(map(object({
      http_method           = string
      resource_key          = optional(string)
      authorization         = optional(string, "NONE")
      authorizer_key        = optional(string)
      api_key_required      = optional(bool, false)
      request_models        = optional(map(string))
      request_parameters    = optional(map(bool))
      request_validator_key = optional(string)
      responses = optional(map(object({
        response_models     = optional(map(string))
        response_parameters = optional(map(bool))
      })), {})
      integration = optional(object({
        type                    = string
        integration_http_method = optional(string)
        uri                     = optional(string)
        credentials             = optional(string)
        request_templates       = optional(map(string))
        request_parameters      = optional(map(string))
        content_handling        = optional(string)
        passthrough_behavior    = optional(string)
        connection_type         = optional(string)
        connection_id           = optional(string)
        cache_key_parameters    = optional(list(string))
        timeout_milliseconds    = optional(number)
        responses = optional(map(object({
          response_parameters = optional(map(string))
          response_templates  = optional(map(string))
          selection_pattern   = optional(string)
        })), {})
      }))
    })), {})
    stage = optional(object({
      name        = string
      description = optional(string)
      variables   = optional(map(string))
      access_log_settings = optional(object({
        destination_arn = string
        format          = string
      }))
      xray_tracing_enabled = optional(bool, false)
    }))
    tags = optional(map(string), {})
  }))
  default = {}

  validation {
    condition     = alltrue([for a in var.apis : a.api_key_source == null || contains(["HEADER", "AUTHORIZER"], a.api_key_source)])
    error_message = "api_key_source must be one of HEADER or AUTHORIZER (case-sensitive)."
  }

  validation {
    condition = alltrue([
      for a in var.apis : a.endpoint_types == null || alltrue([
        for t in a.endpoint_types : contains(["REGIONAL", "EDGE", "PRIVATE"], t)
      ])
    ])
    error_message = "endpoint_types entries must be one of REGIONAL, EDGE or PRIVATE (case-sensitive); PRIVATE needs vpc_endpoint_ids and a consumer-side resource policy."
  }

  validation {
    condition = alltrue([
      for a in var.apis : a.endpoint_types == null || contains(a.endpoint_types, "PRIVATE") || a.vpc_endpoint_ids == null
    ])
    error_message = "vpc_endpoint_ids applies only to PRIVATE endpoint APIs (endpoint_types must contain PRIVATE)."
  }

  validation {
    condition = alltrue([
      for a in var.apis : a.stage == null || can(regex("^[a-zA-Z0-9_-]{1,128}$", a.stage.name))
    ])
    error_message = "stage.name must be up to 128 characters of alphanumerics, underscores and hyphens (stage naming rules)."
  }

  validation {
    condition = alltrue(flatten([
      for a in var.apis : [
        for m in a.methods : contains(["ANY", "DELETE", "GET", "HEAD", "OPTIONS", "PATCH", "POST", "PUT"], m.http_method)
      ]
    ]))
    error_message = "methods.http_method must be one of ANY, DELETE, GET, HEAD, OPTIONS, PATCH, POST or PUT (case-sensitive)."
  }

  validation {
    condition = alltrue(flatten([
      for a in var.apis : [
        for m in a.methods : contains(["NONE", "AWS_IAM", "CUSTOM"], m.authorization)
      ]
    ]))
    error_message = "methods.authorization must be one of NONE, AWS_IAM or CUSTOM (case-sensitive); COGNITO_USER_POOLS authorizers are out of scope."
  }

  validation {
    condition = alltrue(flatten([
      for a in var.apis : [
        for auth in a.authorizers : contains(["TOKEN", "REQUEST"], auth.type)
      ]
    ]))
    error_message = "authorizers.type must be TOKEN (Lambda authorizer) or REQUEST (Lambda authorizer with enriched identity context) — case-sensitive; COGNITO_USER_POOLS is out of scope."
  }

  validation {
    condition = alltrue(flatten([
      for a in var.apis : [
        for m in a.methods : m.integration == null || contains(["AWS", "AWS_PROXY", "HTTP", "HTTP_PROXY", "MOCK"], m.integration.type)
      ]
    ]))
    error_message = "methods.integration.type must be one of AWS, AWS_PROXY, HTTP, HTTP_PROXY or MOCK (case-sensitive)."
  }

  validation {
    condition = alltrue(flatten([
      for a in var.apis : [
        for m in a.methods : m.integration == null || !contains(["AWS", "AWS_PROXY"], m.integration.type) || m.integration.integration_http_method == "POST"
      ]
    ]))
    error_message = "methods.integration.integration_http_method must be POST for AWS and AWS_PROXY integrations (AWS-side invocation rule)."
  }

  validation {
    condition = alltrue(flatten([
      for a in var.apis : [
        for m in a.methods : m.integration == null || !contains(["HTTP", "HTTP_PROXY"], m.integration.type) || m.integration.integration_http_method != null
      ]
    ]))
    error_message = "methods.integration.integration_http_method is required for HTTP and HTTP_PROXY integrations."
  }

  validation {
    condition = alltrue(flatten([
      for a in var.apis : [
        for m in a.methods : m.integration == null || m.integration.content_handling == null || contains(["CONVERT_TO_TEXT", "CONVERT_TO_BINARY"], m.integration.content_handling)
      ]
    ]))
    error_message = "methods.integration.content_handling must be one of CONVERT_TO_TEXT or CONVERT_TO_BINARY (case-sensitive)."
  }

  validation {
    condition = alltrue(flatten([
      for a in var.apis : [
        for m in a.methods : m.integration == null || m.integration.passthrough_behavior == null || contains(["WHEN_NO_MATCH", "WHEN_NO_TEMPLATES", "NEVER"], m.integration.passthrough_behavior)
      ]
    ]))
    error_message = "methods.integration.passthrough_behavior must be one of WHEN_NO_MATCH, WHEN_NO_TEMPLATES or NEVER (case-sensitive)."
  }

  validation {
    condition = alltrue(flatten([
      for a in var.apis : [
        for m in a.methods : m.integration == null || m.integration.connection_type == null || contains(["INTERNET", "VPC_LINK"], m.integration.connection_type)
      ]
    ]))
    error_message = "methods.integration.connection_type must be one of INTERNET or VPC_LINK (case-sensitive)."
  }

  validation {
    condition = alltrue(flatten([
      for a in var.apis : [
        for m in a.methods : m.integration == null || m.integration.timeout_milliseconds == null || m.integration.timeout_milliseconds >= 50 && m.integration.timeout_milliseconds <= 30000
      ]
    ]))
    error_message = "methods.integration.timeout_milliseconds must be between 50 and 30000."
  }
}

variable "api_keys" {
  description = "Map of API keys keyed by an arbitrary identifier (not the key name — names must still be unique). `value` is the generated key string: omit it to have API Gateway generate one (read it from the `api_key_values` output once)."
  type = map(object({
    name        = string
    value       = optional(string)
    enabled     = optional(bool, true)
    description = optional(string)
    tags        = optional(map(string), {})
  }))
  default = {}

  validation {
    condition     = alltrue([for k in var.api_keys : length(trimspace(k.name)) > 0])
    error_message = "name must not be empty or whitespace."
  }
}

variable "usage_plans" {
  description = "Map of usage plans keyed by an arbitrary identifier. `api_stages` binds plan throttling to a stage of a module api (api_key must be a key of var.apis, stage the api's stage name); `api_key_keys` attaches API keys from var.api_keys to the plan (one usage_plan_key per plan x key)."
  type = map(object({
    name        = string
    description = optional(string)
    throttle_settings = optional(object({
      rate_limit  = optional(number)
      burst_limit = optional(number)
    }))
    quota_settings = optional(object({
      limit  = number
      offset = optional(number)
      period = string
    }))
    api_stages   = optional(list(object({ api_key = string, stage = string })), [])
    api_key_keys = optional(list(string), [])
    tags         = optional(map(string), {})
  }))
  default = {}

  validation {
    condition = alltrue([
      for p in var.usage_plans : p.quota_settings == null || contains(["DAILY", "WEEKLY", "MONTHLY"], p.quota_settings.period)
    ])
    error_message = "quota_settings.period must be one of DAILY, WEEKLY or MONTHLY (case-sensitive)."
  }

  validation {
    condition = alltrue([
      for p in var.usage_plans : p.api_stages == null || length(distinct([for s in p.api_stages : "${s.api_key}.${s.stage}"])) == length(p.api_stages)
    ])
    error_message = "usage plan api_stages entries must be unique per api key + stage pair."
  }
}

variable "domain_names" {
  description = "Map of custom domain names keyed by an arbitrary identifier. The certificate is consumer-managed (pair with `aws/acm`): `certificate_arn` for EDGE endpoints, `regional_certificate_arn` for REGIONAL — at least one is required."
  type = map(object({
    domain_name                            = string
    certificate_arn                        = optional(string)
    regional_certificate_arn               = optional(string)
    endpoint_types                         = optional(list(string), ["REGIONAL"])
    security_policy                        = optional(string)
    ownership_verification_certificate_arn = optional(string)
    mutual_tls_authentication = optional(object({
      truststore_uri     = string
      truststore_version = optional(string)
    }))
    tags = optional(map(string), {})
  }))
  default = {}

  validation {
    condition = alltrue([
      for d in var.domain_names : d.certificate_arn != null || d.regional_certificate_arn != null
    ])
    error_message = "certificate_arn (EDGE) or regional_certificate_arn (REGIONAL) is required — a domain name cannot be created without a certificate."
  }

  validation {
    condition     = alltrue([for d in var.domain_names : alltrue([for t in d.endpoint_types : contains(["REGIONAL", "EDGE"], t)])])
    error_message = "endpoint_types entries must be one of REGIONAL or EDGE (case-sensitive)."
  }

  validation {
    condition = alltrue([
      for d in var.domain_names : d.security_policy == null || contains(["TLS_1_0", "TLS_1_2", "TLS_1_3"], d.security_policy)
    ])
    error_message = "security_policy must be one of TLS_1_0, TLS_1_2 or TLS_1_3 (prefer TLS_1_2 or TLS_1_3)."
  }
}

variable "base_path_mappings" {
  description = "Map of base path mappings binding an api (by key) and its stage to a domain. The domain is either a key of var.domain_names (`domain_key` — created by this module) or an externally managed domain name string (`domain_name` — e.g. a domain created by `aws/api-gateway`); exactly one of the two. `base_path` defaults to the root mapping (empty path, imported as `(none)`)."
  type = map(object({
    api_key     = string
    stage_name  = string
    domain_key  = optional(string)
    domain_name = optional(string)
    base_path   = optional(string, "")
  }))
  default = {}

  validation {
    condition     = alltrue([for m in var.base_path_mappings : (m.domain_key == null) != (m.domain_name == null)])
    error_message = "exactly one of domain_key (a key of var.domain_names) or domain_name (an externally managed domain string) must be set per base_path_mappings entry."
  }

  validation {
    condition     = length(var.base_path_mappings) == length(distinct([for k, m in var.base_path_mappings : "${coalesce(m.domain_key, m.domain_name, "<external>")}.${m.base_path}"]))
    error_message = "domain + base_path pairs must be unique across base_path_mappings (two mappings cannot share the same path on one domain)."
  }
}
