# aws/api-gateway-rest

Map-keyed module for API Gateway REST APIs (v1): REST APIs with resource
trees, request validators, models, TOKEN/REQUEST Lambda authorizers,
methods with integrations (AWS_PROXY Lambda proxies, AWS service and HTTP
proxies, mocks) and method/integration responses, one optional stage per
API driven by a managed deployment (redeployed automatically on any
API-content change), API keys, usage plans with per-plan key wiring, and
custom domain names with base path mappings.

HTTP and WebSocket APIs (v2) are a separate module — see `aws/api-gateway`.

## Destroy semantics (read before using)

- Removing an `apis` entry destroys the API and everything attached to
  it
  (resources, methods, integrations, authorizers, stage, deployment,
  usage-plan stage bindings and base path mappings that referenced it).
  Traffic through the execute-api endpoint and any mapped domains stops
  immediately.
- Removing the `stage` object destroys the stage and its deployment
  (deployed routes stop serving; the execute-api URL routes 404 without
  it) — API calls bound to that stage break until a replacement stage
  exists.
- Removing an integration breaks every method referencing it through the
  same `methods` entry (they are one input object — they change
  together). Removing a method removes its integration and responses
  with it.
- Removing an api_keys entry breaks every usage plan attaching it
  (`api_key_keys` plan fails resolving the key); detach from usage
  plans first.
- Removing a domain key destroys the domain and drops all its base path
  mappings (DNS records pointing at it must follow; the certificate is
  consumer-managed and not destroyed).
- `stage.access_log_settings.destination_arn` must point at a log group
  created elsewhere (pair with `aws/cloudwatch`) that allows API
  Gateway's service principal delivery, and requires the account-level
  CloudWatch role (`aws_api_gateway_account`) — set up once per account,
  consumer-side.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `apis` | `map(object)` | `{}` | REST APIs keyed by an arbitrary unique ID; nested `resources`, `models`, `validators`, `authorizers`, `methods`, `stage`. |
| `api_keys` | `map(object)` | `{}` | API keys keyed by an arbitrary unique ID. |
| `usage_plans` | `map(object)` | `{}` | Usage plans keyed by an arbitrary unique ID; per-plan API key attachment via `api_key_keys`. |
| `domain_names` | `map(object)` | `{}` | Custom domain names keyed by an arbitrary unique ID. |
| `base_path_mappings` | `map(object)` | `{}` | Stage-to-domain mappings; domain by key of `domain_names` or an externally managed domain string. |

### `apis` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | API name. |
| `description` | `string` | `null` | API description. |
| `api_key_source` | `string` | `null` | `HEADER` or `AUTHORIZER` (validated) — where API Gateway reads the API key from. |
| `endpoint_types` | `list(string)` | `["REGIONAL"]` | `REGIONAL`, `EDGE` or `PRIVATE` (validated). |
| `vpc_endpoint_ids` | `list(string)` | `null` | Interface VPC endpoint IDs for `PRIVATE` APIs (validated: only with a `PRIVATE` endpoint type). The API's resource policy (needed to actually call a private API) is consumer-side. |
| `disable_execute_api_endpoint` | `bool` | `false` | Turn off the default execute-api endpoint (domains only). |
| `resources` | `map(object)` | `{}` | Resource tree keyed by arbitrary ID, up to 5 nesting levels (deeper chains, dangling parent keys and cycles are rejected); `{path_part ("orders", "{orderId}"), parent_key (same api, null = child of the API root)}`. The root resource (`/`) is implicit — methods attach to it with `resource_key = null`. |
| `models` | `map(object)` | `{}` | Models keyed by name (the key is the model name); `{content_type, schema (JSON string)}`. |
| `validators` | `map(object)` | `{}` | Request validators keyed by arbitrary ID; `{name, validate_request_body, validate_request_parameters}`. |
| `authorizers` | `map(object)` | `{}` | Lambda authorizers keyed by arbitrary ID; see below. |
| `methods` | `map(object)` | `{}` | Methods keyed by arbitrary ID; see below. |
| `stage` | `object` | `null` | Single stage per api; `{name, description, variables, access_log_settings {destination_arn, format}, xray_tracing_enabled}`. Absent ⇒ no deployment or stage. |
| `tags` | `map(string)` | `{}` | Tags; merged with `Name = name`. |

### `authorizers` object

`{name, type (TOKEN or REQUEST, validated — COGNITO_USER_POOLS is out of
scope), authorizer_uri (Lambda invoke ARN path form, required for both
types), identity_source, authorizer_credentials (IAM role for the
invoke, consumer-side — pair with `aws/iam-role`),
authorizer_result_ttl_in_seconds (default 300),
identity_validation_expression}`.

### `methods` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `http_method` | `string` | — | `ANY`, `DELETE`, `GET`, `HEAD`, `OPTIONS`, `PATCH`, `POST` or `PUT` (validated). |
| `resource_key` | `string` | `null` | Key of the same api's `resources` (precondition); `null` attaches the method to the API root resource. |
| `authorization` | `string` | `NONE` | `NONE`, `AWS_IAM` or `CUSTOM` (validated). |
| `authorizer_key` | `string` | `null` | Key of the same api's `authorizers`; only honoured with `authorization = "CUSTOM"` (precondition). |
| `api_key_required` | `bool` | `false` | Require an API key on this method. |
| `request_models` | `map(string)` | `null` | Content type => model name (e.g. `"application/json" = "order"`). |
| `request_parameters` | `map(bool)` | `null` | `method.request.*` parameter => required (`"method.request.querystring.limit" = true`). |
| `request_validator_key` | `string` | `null` | Key of the same api's `validators`. |
| `responses` | `map(object)` | `{}` | Method responses keyed by status code; `{response_models (content type => model name), response_parameters (method.response.header.* => required bool)}`. |
| `integration` | `object` | `null` | The backend integration; see below. `null` ⇒ method without an integration (declared only, serves nothing). |

### `integration` object

`{type (AWS_PROXY, AWS, HTTP_PROXY, HTTP or MOCK, validated;
AWS/AWS_PROXY require `integration_http_method = "POST"`, HTTP/HTTP_PROXY
require it set — validated), integration_http_method, uri (Lambda invoke
ARN path form for AWS_PROXY, HTTP endpoint for proxies, ARN for AWS
service integrations), credentials (IAM role ARN for AWS/HTTP
integrations, consumer-side), request_templates, request_parameters
(integration.request.* => value), content_handling
(CONVERT_TO_TEXT/CONVERT_TO_BINARY, validated), passthrough_behavior
(WHEN_NO_MATCH/WHEN_NO_TEMPLATES/NEVER, validated), connection_type +
connection_id (VPC_LINK needs the VPC link consumer-side, validated),
cache_key_parameters, timeout_milliseconds (50–30000, validated),
responses (integration responses keyed by status code:
{response_parameters (method.response.header.* => template string),
response_templates, selection_pattern})}`.

### `api_keys` object

`{name, value (the key string; omit to have API Gateway generate one and
read it from the `api_key_values` output), enabled (default true),
description, tags}`.

### `usage_plans` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Usage plan name. |
| `description` | `string` | `null` | Usage plan description. |
| `throttle_settings` | `object` | `null` | `{rate_limit, burst_limit}`. |
| `quota_settings` | `object` | `null` | `{limit, offset, period (DAILY/WEEKLY/MONTHLY, validated)}`. |
| `api_stages` | `list(object)` | `[]` | Stage bindings; `{api_key (a key of `apis`, precondition), stage (the api's stage name)}`. |
| `api_key_keys` | `list(string)` | `[]` | Keys of `api_keys` to attach (precondition); one `aws_api_gateway_usage_plan_key` per plan x key. |
| `tags` | `map(string)` | `{}` | Tags. |

### `domain_names` object

`{domain_name, certificate_arn (EDGE), regional_certificate_arn
(REGIONAL) — at least one required (validated), endpoint_types
(REGIONAL/EDGE, validated; default ["REGIONAL"]), security_policy
(TLS_1_0/TLS_1_2/TLS_1_3, validated),
ownership_verification_certificate_arn, mutual_tls_authentication
{truststore_uri, truststore_version}, tags}`. The certificate is not
created here (pair with `aws/acm`).

### `base_path_mappings` object

`{api_key (a key of `apis`, precondition), stage_name, domain_key (a key
of `domain_names`) or domain_name (an externally managed domain string,
e.g. a domain created by `aws/api-gateway`) — exactly one (validated),
base_path (default "", the root mapping)}`. `domain + base_path` pairs
are unique (validated).

## Outputs

`api_ids`, `api_arns`, `api_execution_arns`, `api_root_resource_ids`.
`stage_ids`, `stage_invoke_urls` (one stage per api with a stage object).
`resource_ids`, `method_ids`, `integration_ids`, `model_ids`,
`validator_ids`, `authorizer_ids` — maps of `"api-key.sub-key"` => id.
`api_key_ids`, `api_key_values` (sensitive; present when the key string
was generated). `usage_plan_ids`. `domain_regional_names` (Route 53
alias target), `domain_regional_zone_ids` (alias zone id).
`base_path_mapping_ids`.

## Example

```hcl
module "orders_api" {
  source = "git::ssh://git@github.com/example/terraform-modules.git//modules/aws/api-gateway-rest?ref=v2.78.0"

  apis = {
    "orders" = {
      name           = "example-orders"
      api_key_source = "HEADER"
      resources = {
        "orders" = {
          path_part = "orders"
        }
      }
      methods = {
        "get-orders" = {
          http_method  = "GET"
          resource_key = "orders"
          integration = {
            type                    = "AWS_PROXY"
            integration_http_method = "POST"
            uri                     = "arn:aws:apigateway:eu-central-1:lambda:path/2015-03-31/functions/arn:aws:lambda:eu-central-1:111111111111:function:example-get-orders/invocations"
          }
          responses = {
            "200" = {
              response_models = {
                "application/json" = "Empty"
              }
            }
          }
        }
        "post-orders" = {
          http_method           = "POST"
          resource_key          = "orders"
          authorization         = "CUSTOM"
          authorizer_key        = "token"
          request_validator_key = "body"
          integration = {
            type                    = "AWS_PROXY"
            integration_http_method = "POST"
            uri                     = "arn:aws:apigateway:eu-central-1:lambda:path/2015-03-31/functions/arn:aws:lambda:eu-central-1:111111111111:function:example-create-order/invocations"
          }
          responses = {
            "201" = {}
          }
        }
      }
      authorizers = {
        "token" = {
          name            = "example-token-authorizer"
          type            = "TOKEN"
          authorizer_uri  = "arn:aws:apigateway:eu-central-1:lambda:path/2015-03-31/functions/arn:aws:lambda:eu-central-1:111111111111:function:example-authorizer/invocations"
          identity_source = "method.request.header.Authorization"
        }
      }
      validators = {
        "body" = {
          name                  = "validate-body"
          validate_request_body = true
        }
      }
      stage = {
        name = "v1"
        access_log_settings = {
          destination_arn = "arn:aws:logs:eu-central-1:111111111111:log-group:/example/apigateway"
          format          = "$context.identity.sourceIp $context.requestTime \"$context.httpMethod $context.resourcePath\" $context.status"
        }
      }
    }
  }
  api_keys = {
    "mobile" = {
      name = "example-mobile-client"
    }
  }
  usage_plans = {
    "standard" = {
      name              = "example-standard-plan"
      throttle_settings = {
        rate_limit  = 100
        burst_limit = 200
      }
      api_stages = [
        {
          api_key = "orders"
          stage   = "v1"
        }
      ]
      api_key_keys = ["mobile"]
    }
  }
  domain_names = {
    "orders" = {
      domain_name              = "orders.example.example"
      regional_certificate_arn = "arn:aws:acm:eu-central-1:111111111111:certificate/00000000-0000-0000-0000-000000000000"
      security_policy          = "TLS_1_2"
    }
  }
  base_path_mappings = {
    "orders" = {
      api_key    = "orders"
      stage_name = "v1"
      domain_key = "orders"
    }
  }
}
```

## Notes

- Keys are arbitrary unique identifiers, not resource names — two APIs
  may share a name; the key disambiguates. Model map keys are the
  exception: the key is the model name (models are addressed by name).
- Redeployment: the stage's deployment is recreated whenever any part of
  the API's configuration (resources, methods with their integrations
  and responses, models, validators, authorizers) changes — the
  deployment is hashed (`triggers.redeployment`) and replaced with
  `create_before_destroy`, so the stage re-points before the old
  deployment is destroyed. Deleting and re-adding the stage object works
  for the same reason.
- A custom domain name object is created exactly once, by one module:
  the `aws_api_gateway_domain_name` resource here and the
  `aws_apigatewayv2_domain_name` resource in `aws/api-gateway` are two
  resources over the same AWS-side name — the second create fails. A
  regional domain created through the v2 module (`aws/api-gateway`) can
  carry both HTTP-API mappings and REST base path mappings (from this
  module, via `domain_name`); mixing REST and HTTP APIs on one domain
  requires the v2-created domain object. A domain created here can only
  take REST base path mappings.
- IAM for authorizers and integrations: `authorizer_credentials` and
  `credentials` need an IAM role with the invoke/execute permissions
  (pair with `aws/iam-role`); Lambda-based AWS_PROXY integrations need a
  Lambda permission for the API's `execution_arn`.
- Stage access logs additionally require the account-level CloudWatch
  role (`aws_api_gateway_account`) — set up once per account,
  consumer-side.
- Out of scope: `method_settings` (per-path throttling/logging),
  gateway responses, REST API policy + WAF association, OpenAPI `body`
  import, documentation parts, client certificates, canary settings,
  binary media types, private `domain_name_id`, COGNITO_USER_POOLS
  authorizers.
- The provider version floor for the resources used is `>= 6.0.0`.

## Import

`aws_api_gateway_rest_api` ← api id.
`aws_api_gateway_resource` ← `<api-id>/<resource-id>`.
`aws_api_gateway_method` ← `<api-id>/<http-method>/<resource-id>`.
`aws_api_gateway_method_response` ←
`<api-id>/<http-method>/<resource-id>/<status-code>`.
`aws_api_gateway_integration` ← `<api-id>/<http-method>/<resource-id>`.
`aws_api_gateway_integration_response` ←
`<api-id>/<http-method>/<resource-id>/<status-code>`.
`aws_api_gateway_request_validator` ← `<api-id>/<validator-name>`.
`aws_api_gateway_model` ← `<api-id>/<model-name>`.
`aws_api_gateway_authorizer` ← `<api-id>/<authorizer-id>`.
`aws_api_gateway_deployment` ← deployment id.
`aws_api_gateway_stage` ← `<api-id>/<stage-name>`.
`aws_api_gateway_api_key` ← API key id.
`aws_api_gateway_usage_plan` ← usage plan id.
`aws_api_gateway_usage_plan_key` ← `<usage-plan-id>/<api-key-id>`.
`aws_api_gateway_domain_name` ← domain name.
`aws_api_gateway_base_path_mapping` ← `<domain-name>/<base-path>` — the
root mapping imports as `<domain-name>/` (trailing slash; the empty
base path is normalized to `(none)` on the API side).
