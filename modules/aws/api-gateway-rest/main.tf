resource "aws_api_gateway_rest_api" "api" {
  for_each = var.apis

  name                         = each.value.name
  description                  = each.value.description
  api_key_source               = each.value.api_key_source
  disable_execute_api_endpoint = each.value.disable_execute_api_endpoint

  endpoint_configuration {
    types            = each.value.endpoint_types
    vpc_endpoint_ids = each.value.vpc_endpoint_ids
  }

  tags = merge(each.value.tags, { Name = each.value.name })

  lifecycle {
    precondition {
      condition     = alltrue([for k, d in local.resource_depth : d > 0])
      error_message = "resources parent chains must resolve within the module's 5 nesting levels (parent_key = null for a root-level resource, parent_key chains to another resource; dangling parent_key references, cycles and chains deeper than 5 levels are rejected)."
    }
  }
}

resource "aws_api_gateway_resource" "level_1" {
  for_each = { for k, r in local.resources : k => r if local.resource_depth[k] == 1 }

  rest_api_id = aws_api_gateway_rest_api.api[each.value.api_key].id
  parent_id   = aws_api_gateway_rest_api.api[each.value.api_key].root_resource_id
  path_part   = each.value.path_part
}

resource "aws_api_gateway_resource" "level_2" {
  for_each = { for k, r in local.resources : k => r if local.resource_depth[k] == 2 }

  rest_api_id = aws_api_gateway_rest_api.api[each.value.api_key].id
  parent_id   = aws_api_gateway_resource.level_1["${each.value.api_key}.${each.value.parent_key}"].id
  path_part   = each.value.path_part

  lifecycle {
    precondition {
      condition     = contains(keys(var.apis[each.value.api_key].resources), each.value.parent_key)
      error_message = "resource \"${each.key}\": parent_key \"${each.value.parent_key}\" must be a key of the same api's resources (parent resources are created before their children through the reference)."
    }
  }
}

resource "aws_api_gateway_resource" "level_3" {
  for_each = { for k, r in local.resources : k => r if local.resource_depth[k] == 3 }

  rest_api_id = aws_api_gateway_rest_api.api[each.value.api_key].id
  parent_id   = aws_api_gateway_resource.level_2["${each.value.api_key}.${each.value.parent_key}"].id
  path_part   = each.value.path_part

  lifecycle {
    precondition {
      condition     = contains(keys(var.apis[each.value.api_key].resources), each.value.parent_key)
      error_message = "resource \"${each.key}\": parent_key \"${each.value.parent_key}\" must be a key of the same api's resources (parent resources are created before their children through the reference)."
    }
  }
}

resource "aws_api_gateway_resource" "level_4" {
  for_each = { for k, r in local.resources : k => r if local.resource_depth[k] == 4 }

  rest_api_id = aws_api_gateway_rest_api.api[each.value.api_key].id
  parent_id   = aws_api_gateway_resource.level_3["${each.value.api_key}.${each.value.parent_key}"].id
  path_part   = each.value.path_part

  lifecycle {
    precondition {
      condition     = contains(keys(var.apis[each.value.api_key].resources), each.value.parent_key)
      error_message = "resource \"${each.key}\": parent_key \"${each.value.parent_key}\" must be a key of the same api's resources (parent resources are created before their children through the reference)."
    }
  }
}

resource "aws_api_gateway_resource" "level_5" {
  for_each = { for k, r in local.resources : k => r if local.resource_depth[k] == 5 }

  rest_api_id = aws_api_gateway_rest_api.api[each.value.api_key].id
  parent_id   = aws_api_gateway_resource.level_4["${each.value.api_key}.${each.value.parent_key}"].id
  path_part   = each.value.path_part

  lifecycle {
    precondition {
      condition     = contains(keys(var.apis[each.value.api_key].resources), each.value.parent_key)
      error_message = "resource \"${each.key}\": parent_key \"${each.value.parent_key}\" must be a key of the same api's resources (parent resources are created before their children through the reference)."
    }
  }
}

resource "aws_api_gateway_request_validator" "validator" {
  for_each = local.validators

  rest_api_id                 = aws_api_gateway_rest_api.api[each.value.api_key].id
  name                        = each.value.name
  validate_request_body       = each.value.validate_request_body
  validate_request_parameters = each.value.validate_request_parameters
}

resource "aws_api_gateway_model" "model" {
  for_each = local.models

  rest_api_id  = aws_api_gateway_rest_api.api[each.value.api_key].id
  name         = each.value.name
  content_type = each.value.content_type
  schema       = each.value.schema
}

resource "aws_api_gateway_authorizer" "authorizer" {
  for_each = local.authorizers

  rest_api_id                      = aws_api_gateway_rest_api.api[each.value.api_key].id
  name                             = each.value.name
  type                             = each.value.type
  authorizer_uri                   = each.value.authorizer_uri
  identity_source                  = each.value.identity_source
  authorizer_credentials           = each.value.authorizer_credentials
  authorizer_result_ttl_in_seconds = each.value.authorizer_result_ttl_in_seconds
  identity_validation_expression   = each.value.identity_validation_expression
}

resource "aws_api_gateway_method" "method" {
  for_each = local.methods

  rest_api_id          = aws_api_gateway_rest_api.api[each.value.api_key].id
  resource_id          = each.value.resource_id
  http_method          = each.value.http_method
  authorization        = each.value.authorization
  authorizer_id        = each.value.authorizer_id
  api_key_required     = each.value.api_key_required
  request_models       = each.value.request_models
  request_parameters   = each.value.request_parameters
  request_validator_id = each.value.request_validator_id

  depends_on = [aws_api_gateway_resource.level_1, aws_api_gateway_resource.level_2, aws_api_gateway_resource.level_3, aws_api_gateway_resource.level_4, aws_api_gateway_resource.level_5]

  lifecycle {
    precondition {
      condition     = each.value.resource_key == null || contains(keys(var.apis[each.value.api_key].resources), each.value.resource_key)
      error_message = "method \"${each.key}\": resource_key \"${coalesce(each.value.resource_key, "(root)")}\" must be a key of the same api's resources (null attaches to the API root resource)."
    }

    precondition {
      condition     = each.value.authorizer_key == null || contains(keys(var.apis[each.value.api_key].authorizers), each.value.authorizer_key)
      error_message = "method \"${each.key}\": authorizer_key \"${coalesce(each.value.authorizer_key, "(none)")}\" must be a key of the same api's authorizers."
    }

    precondition {
      condition     = each.value.request_validator_key == null || contains(keys(var.apis[each.value.api_key].validators), each.value.request_validator_key)
      error_message = "method \"${each.key}\": request_validator_key \"${coalesce(each.value.request_validator_key, "(none)")}\" must be a key of the same api's validators."
    }

    precondition {
      condition     = each.value.authorizer_key == null || each.value.authorization == "CUSTOM"
      error_message = "method \"${each.key}\": authorizer_key (\"${coalesce(each.value.authorizer_key, "(none)")}\") is only honoured for authorization = \"CUSTOM\" (NONE and AWS_IAM ignore it; set authorization = CUSTOM to use the authorizer)."
    }
  }
}

resource "aws_api_gateway_method_response" "method_response" {
  for_each = local.method_responses

  rest_api_id         = aws_api_gateway_rest_api.api[each.value.api_key].id
  resource_id         = each.value.resource_id
  http_method         = each.value.http_method
  status_code         = each.value.status_code
  response_models     = each.value.response_models
  response_parameters = each.value.response_parameters

  depends_on = [aws_api_gateway_method.method]
}

resource "aws_api_gateway_integration" "integration" {
  for_each = local.integrations

  rest_api_id             = aws_api_gateway_rest_api.api[each.value.api_key].id
  resource_id             = each.value.resource_id
  http_method             = each.value.http_method
  type                    = each.value.integration.type
  integration_http_method = each.value.integration.integration_http_method
  uri                     = each.value.integration.uri
  credentials             = each.value.integration.credentials
  request_templates       = each.value.integration.request_templates
  request_parameters      = each.value.integration.request_parameters
  content_handling        = each.value.integration.content_handling
  passthrough_behavior    = each.value.integration.passthrough_behavior
  connection_type         = each.value.integration.connection_type
  connection_id           = each.value.integration.connection_id
  cache_key_parameters    = each.value.integration.cache_key_parameters
  timeout_milliseconds    = each.value.integration.timeout_milliseconds

  depends_on = [aws_api_gateway_method.method]

  lifecycle {
    precondition {
      condition     = each.value.integration.connection_type != "VPC_LINK" || each.value.integration.connection_id != null
      error_message = "integration \"${each.key}\": connection_type VPC_LINK requires connection_id (the VPC link itself is created consumer-side)."
    }
  }
}

resource "aws_api_gateway_integration_response" "integration_response" {
  for_each = local.integration_responses

  rest_api_id         = aws_api_gateway_rest_api.api[each.value.api_key].id
  resource_id         = each.value.resource_id
  http_method         = each.value.http_method
  status_code         = each.value.status_code
  response_parameters = each.value.response_parameters
  response_templates  = each.value.response_templates
  selection_pattern   = each.value.selection_pattern

  depends_on = [aws_api_gateway_integration.integration]
}

resource "aws_api_gateway_deployment" "deployment" {
  for_each = local.apis_with_stage

  rest_api_id = aws_api_gateway_rest_api.api[each.key].id
  description = "deployment for stage ${each.value.stage.name}"
  triggers = {
    redeployment = sha1(jsonencode(local.api_definitions[each.key]))
  }

  lifecycle {
    create_before_destroy = true
  }

  depends_on = [
    aws_api_gateway_resource.level_1,
    aws_api_gateway_resource.level_2,
    aws_api_gateway_resource.level_3,
    aws_api_gateway_resource.level_4,
    aws_api_gateway_resource.level_5,
    aws_api_gateway_method.method,
    aws_api_gateway_method_response.method_response,
    aws_api_gateway_integration.integration,
    aws_api_gateway_integration_response.integration_response,
    aws_api_gateway_model.model,
    aws_api_gateway_request_validator.validator,
    aws_api_gateway_authorizer.authorizer,
  ]
}

resource "aws_api_gateway_stage" "stage" {
  for_each = local.apis_with_stage

  rest_api_id          = aws_api_gateway_rest_api.api[each.key].id
  stage_name           = each.value.stage.name
  deployment_id        = aws_api_gateway_deployment.deployment[each.key].id
  description          = each.value.stage.description
  variables            = each.value.stage.variables
  xray_tracing_enabled = each.value.stage.xray_tracing_enabled

  dynamic "access_log_settings" {
    for_each = each.value.stage.access_log_settings != null ? [each.value.stage.access_log_settings] : []
    content {
      destination_arn = access_log_settings.value.destination_arn
      format          = access_log_settings.value.format
    }
  }

  tags = merge(each.value.tags, { Name = "${each.value.name}-${each.value.stage.name}" })
}

resource "aws_api_gateway_api_key" "api_key" {
  for_each = var.api_keys

  name        = each.value.name
  value       = each.value.value
  enabled     = each.value.enabled
  description = each.value.description
  tags        = merge(each.value.tags, { Name = each.value.name })
}

resource "aws_api_gateway_usage_plan" "usage_plan" {
  for_each = var.usage_plans

  name        = each.value.name
  description = each.value.description
  tags        = each.value.tags

  dynamic "api_stages" {
    for_each = each.value.api_stages
    content {
      api_id = aws_api_gateway_rest_api.api[api_stages.value.api_key].id
      stage  = api_stages.value.stage
    }
  }

  dynamic "throttle_settings" {
    for_each = each.value.throttle_settings != null ? [each.value.throttle_settings] : []
    content {
      rate_limit  = throttle_settings.value.rate_limit
      burst_limit = throttle_settings.value.burst_limit
    }
  }

  dynamic "quota_settings" {
    for_each = each.value.quota_settings != null ? [each.value.quota_settings] : []
    content {
      limit  = quota_settings.value.limit
      offset = quota_settings.value.offset
      period = quota_settings.value.period
    }
  }

  depends_on = [aws_api_gateway_stage.stage]

  lifecycle {
    precondition {
      condition     = alltrue([for s in each.value.api_stages : contains(keys(var.apis), s.api_key)])
      error_message = "usage_plan \"${each.key}\": api_stages.api_key entries must be keys of var.apis."
    }

    precondition {
      condition     = alltrue([for s in each.value.api_stages : try(s.stage == var.apis[s.api_key].stage.name, false)])
      error_message = "usage_plan \"${each.key}\": api_stages.stage entries must match the stage name of the referenced api (an api without a stage object cannot be bound)."
    }
  }
}

resource "aws_api_gateway_usage_plan_key" "usage_plan_key" {
  for_each = local.usage_plan_keys

  key_id        = aws_api_gateway_api_key.api_key[each.value.api_key].id
  key_type      = "API_KEY"
  usage_plan_id = aws_api_gateway_usage_plan.usage_plan[each.value.usage_plan_key].id

  lifecycle {
    precondition {
      condition     = contains(keys(var.api_keys), each.value.api_key)
      error_message = "usage_plan_key \"${each.key}\": api_key \"${each.value.api_key}\" must be a key of var.api_keys."
    }
  }
}

resource "aws_api_gateway_domain_name" "domain" {
  for_each = var.domain_names

  domain_name                            = each.value.domain_name
  certificate_arn                        = each.value.certificate_arn
  regional_certificate_arn               = each.value.regional_certificate_arn
  security_policy                        = each.value.security_policy
  ownership_verification_certificate_arn = each.value.ownership_verification_certificate_arn

  endpoint_configuration {
    types = each.value.endpoint_types
  }

  dynamic "mutual_tls_authentication" {
    for_each = each.value.mutual_tls_authentication != null ? [each.value.mutual_tls_authentication] : []
    content {
      truststore_uri     = mutual_tls_authentication.value.truststore_uri
      truststore_version = mutual_tls_authentication.value.truststore_version
    }
  }

  tags = merge(each.value.tags, { Name = each.value.domain_name })
}

resource "aws_api_gateway_base_path_mapping" "base_path_mapping" {
  for_each = local.base_path_mappings

  api_id      = aws_api_gateway_rest_api.api[each.value.api_key].id
  stage_name  = each.value.stage_name
  domain_name = each.value.domain_name
  base_path   = each.value.base_path

  depends_on = [aws_api_gateway_stage.stage]
  lifecycle {
    precondition {
      condition     = each.value.domain_key == null || contains(keys(var.domain_names), each.value.domain_key)
      error_message = "base_path_mapping \"${each.key}\": domain_key \"${coalesce(each.value.domain_key, "(external)")}\" must be a key of var.domain_names."
    }

    precondition {
      condition     = contains(keys(var.apis), each.value.api_key)
      error_message = "base_path_mapping \"${each.key}\": api_key \"${each.value.api_key}\" must be a key of var.apis."
    }
  }
}

locals {
  resources = merge([
    for api_key, api in var.apis : {
      for res_key, res in api.resources : "${api_key}.${res_key}" => {
        api_key    = api_key
        path_part  = res.path_part
        parent_key = res.parent_key
      }
    }
  ]...)

  depth_1 = { for k, r in local.resources : k => r.parent_key == null }
  depth_2 = { for k, r in local.resources : k => r.parent_key != null && try(local.depth_1["${r.api_key}.${r.parent_key}"], false) }
  depth_3 = { for k, r in local.resources : k => r.parent_key != null && try(local.depth_2["${r.api_key}.${r.parent_key}"], false) }
  depth_4 = { for k, r in local.resources : k => r.parent_key != null && try(local.depth_3["${r.api_key}.${r.parent_key}"], false) }
  depth_5 = { for k, r in local.resources : k => r.parent_key != null && try(local.depth_4["${r.api_key}.${r.parent_key}"], false) }

  resource_depth = {
    for k, r in local.resources : k =>
    local.depth_1[k] ? 1 : local.depth_2[k] ? 2 : local.depth_3[k] ? 3 : local.depth_4[k] ? 4 : local.depth_5[k] ? 5 : 0
  }

  resource_ids = merge([
    for level in [aws_api_gateway_resource.level_1, aws_api_gateway_resource.level_2, aws_api_gateway_resource.level_3, aws_api_gateway_resource.level_4, aws_api_gateway_resource.level_5] : {
      for k, r in level : k => r.id
    }
  ]...)

  validators = merge([
    for api_key, api in var.apis : {
      for validator_key, validator in api.validators : "${api_key}.${validator_key}" => {
        api_key                     = api_key
        name                        = validator.name
        validate_request_body       = validator.validate_request_body
        validate_request_parameters = validator.validate_request_parameters
      }
    }
  ]...)

  models = merge([
    for api_key, api in var.apis : {
      for model_key, model in api.models : "${api_key}.${model_key}" => {
        api_key      = api_key
        name         = model_key
        content_type = model.content_type
        schema       = model.schema
      }
    }
  ]...)

  authorizers = merge([
    for api_key, api in var.apis : {
      for auth_key, auth in api.authorizers : "${api_key}.${auth_key}" => {
        api_key                          = api_key
        name                             = auth.name
        type                             = auth.type
        authorizer_uri                   = auth.authorizer_uri
        identity_source                  = auth.identity_source
        authorizer_credentials           = auth.authorizer_credentials
        authorizer_result_ttl_in_seconds = auth.authorizer_result_ttl_in_seconds
        identity_validation_expression   = auth.identity_validation_expression
      }
    }
  ]...)

  methods = merge([
    for api_key, api in var.apis : {
      for method_key, method in api.methods : "${api_key}.${method_key}" => {
        api_key               = api_key
        resource_key          = method.resource_key
        resource_id           = method.resource_key != null ? local.resource_ids["${api_key}.${method.resource_key}"] : aws_api_gateway_rest_api.api[api_key].root_resource_id
        http_method           = method.http_method
        authorization         = method.authorization
        authorizer_key        = method.authorizer_key
        authorizer_id         = method.authorizer_key != null ? aws_api_gateway_authorizer.authorizer["${api_key}.${method.authorizer_key}"].id : null
        api_key_required      = method.api_key_required
        request_models        = method.request_models
        request_parameters    = method.request_parameters
        request_validator_key = method.request_validator_key
        request_validator_id  = method.request_validator_key != null ? aws_api_gateway_request_validator.validator["${api_key}.${method.request_validator_key}"].id : null
        responses             = method.responses
        integration           = method.integration
      }
    }
  ]...)

  method_responses = merge([
    for method_key, method in local.methods : {
      for status_code, response in method.responses : "${method_key}.${status_code}" => {
        api_key             = method.api_key
        resource_id         = method.resource_id
        http_method         = method.http_method
        status_code         = status_code
        response_models     = response.response_models
        response_parameters = response.response_parameters
      }
    }
  ]...)

  integrations = {
    for method_key, method in local.methods : method_key => method
    if method.integration != null
  }

  integration_responses = merge([
    for method_key, method in local.integrations : {
      for status_code, response in method.integration.responses : "${method_key}.${status_code}" => {
        api_key             = method.api_key
        resource_id         = method.resource_id
        http_method         = method.http_method
        status_code         = status_code
        response_parameters = response.response_parameters
        response_templates  = response.response_templates
        selection_pattern   = response.selection_pattern
      }
    }
  ]...)

  usage_plan_keys = merge([
    for plan_key, plan in var.usage_plans : {
      for api_key in plan.api_key_keys : "${plan_key}.${api_key}" => {
        usage_plan_key = plan_key
        api_key        = api_key
      }
    }
  ]...)

  base_path_mappings = {
    for mapping_key, mapping in var.base_path_mappings : mapping_key => merge(mapping, {
      domain_name = mapping.domain_name != null ? mapping.domain_name : var.domain_names[mapping.domain_key].domain_name
    })
  }

  apis_with_stage = { for api_key, api in var.apis : api_key => api if api.stage != null }

  api_definitions = {
    for api_key, api in var.apis : api_key => {
      resources   = api.resources
      methods     = api.methods
      models      = api.models
      validators  = api.validators
      authorizers = api.authorizers
    }
  }
}
