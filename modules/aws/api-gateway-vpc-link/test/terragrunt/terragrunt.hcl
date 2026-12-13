terraform {
  source = "../../"
}

# Example inputs (commented). To validate against AWS, replace the inputs below
# with real values (needs AWS creds). terragrunt validate with an empty map
# needs no creds.
#
# inputs = {
#   vpc_links = {
#     "rest-api" = {
#       name        = "example-rest"
#       type        = "REST"
#       description = "Private integration for the REST API"
#       target_arns = ["arn:aws:elasticloadbalancing:eu-west-1:123456789012:loadbalancer/net/example/0123456789abcdef"]
#     }
#
#     "http-api" = {
#       name               = "example-http"
#       type               = "HTTP"
#       subnet_ids         = ["subnet-0123456789abcdef0", "subnet-0fedcba9876543210"]
#       security_group_ids = ["sg-0123456789abcdef0"]
#     }
#   }
# }

inputs = {
  vpc_links = {}
}
