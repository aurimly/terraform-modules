terraform {
  source = "../../"
}

# Example inputs (commented). To validate against AWS, replace the inputs below
# with real values (needs AWS creds). terragrunt validate with empty maps
# needs no creds.
#
# inputs = {
#   namespaces = {
#     "internal" = {
#       name   = "example.internal"
#       type   = "PRIVATE_DNS"
#       vpc_id = "vpc-0123456789abcdef0"
#     }
#
#     "connect" = {
#       name = "example-connect"
#       type = "HTTP"
#     }
#   }
#
#   services = {
#     "api-dns" = {
#       name          = "api"
#       namespace_key = "internal"
#
#       dns_config = {
#         routing_policy = "MULTIVALUE"
#         dns_records = {
#           "a" = { ttl = 10, type = "A" }
#         }
#       }
#     }
#
#     "api-connect" = {
#       name          = "api-connect"
#       namespace_key = "connect"
#     }
#   }
# }

inputs = {
  namespaces = {}
  services   = {}
}
