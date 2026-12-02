terraform {
  source = "../../"
}

# Example inputs (commented). To validate against AWS, replace the inputs below
# with real values (needs AWS creds). terragrunt validate with an empty map
# needs no creds.
#
# inputs = {
#   apis = {
#     "orders" = {
#       name          = "example-orders"
#       api_key_source = "HEADER"
#       resources = {
#         "orders" = {
#           path_part = "orders"
#         }
#         "order-id" = {
#           path_part  = "{orderId}"
#           parent_key = "orders"
#         }
#       }
#       models = {
#         "order" = {
#           content_type = "application/json"
#           schema       = "{\"type\":\"object\"}"
#         }
#       }
#       validators = {
#         "body" = {
#           name                  = "validate-body"
#           validate_request_body = true
#         }
#       }
#       authorizers = {
#         "lambda" = {
#           name           = "example-token-authorizer"
#           type           = "TOKEN"
#           authorizer_uri = "arn:aws:apigateway:eu-central-1:lambda:path/2015-03-31/functions/arn:aws:lambda:eu-central-1:111111111111:function:example-authorizer/invocations"
#           identity_source = "method.request.header.Authorization"
#         }
#       }
#       methods = {
#         "get-orders" = {
#           http_method  = "GET"
#           resource_key = "orders"
#           request_parameters = {
#             "method.request.querystring.limit" = true
#           }
#           integration = {
#             type                    = "AWS_PROXY"
#             integration_http_method = "POST"
#             uri                     = "arn:aws:apigateway:eu-central-1:lambda:path/2015-03-31/functions/arn:aws:lambda:eu-central-1:111111111111:function:example-get-orders/invocations"
#           }
#           responses = {
#             "200" = {
#               response_models = {
#                 "application/json" = "Empty"
#               }
#             }
#           }
#         }
#         "post-order" = {
#           http_method        = "POST"
#           resource_key       = "orders"
#           request_validator_key = "body"
#           request_models = {
#             "application/json" = "order"
#           }
#           integration = {
#             type                    = "AWS_PROXY"
#             integration_http_method = "POST"
#             uri                     = "arn:aws:apigateway:eu-central-1:lambda:path/2015-03-31/functions/arn:aws:lambda:eu-central-1:111111111111:function:example-create-order/invocations"
#           }
#           responses = {
#             "201" = {}
#           }
#         }
#       }
#       stage = {
#         name        = "v1"
#         description = "example production stage"
#         access_log_settings = {
#           destination_arn = "arn:aws:logs:eu-central-1:111111111111:log-group:/example/apigateway"
#           format          = "$context.identity.sourceIp $context.requestTime \"$context.httpMethod $context.resourcePath\" $context.status"
#         }
#       }
#     }
#   }
#   api_keys = {
#     "mobile" = {
#       name        = "example-mobile-client"
#       description = "example mobile client key"
#     }
#   }
#   usage_plans = {
#     "standard" = {
#       name        = "example-standard-plan"
#       description = "example usage plan"
#       throttle_settings = {
#         rate_limit  = 100
#         burst_limit = 200
#       }
#       api_stages = [
#         {
#           api_key = "orders"
#           stage   = "v1"
#         }
#       ]
#       api_key_keys = ["mobile"]
#     }
#   }
#   domain_names = {
#     "orders" = {
#       domain_name              = "orders.example.example"
#       regional_certificate_arn = "arn:aws:acm:eu-central-1:111111111111:certificate/00000000-0000-0000-0000-000000000000"
#       security_policy          = "TLS_1_2"
#     }
#   }
#   base_path_mappings = {
#     "orders" = {
#       api_key    = "orders"
#       stage_name = "v1"
#       domain_key = "orders"
#     }
#   }
# }

inputs = {
  apis               = {}
  api_keys           = {}
  usage_plans        = {}
  domain_names       = {}
  base_path_mappings = {}
}
