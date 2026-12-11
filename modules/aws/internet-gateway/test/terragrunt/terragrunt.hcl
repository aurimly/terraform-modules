terraform {
  source = "../../"
}

# Example inputs (commented). To validate against AWS, replace the inputs below
# with real values (needs AWS creds). terragrunt validate with empty maps
# needs no creds.
#
# inputs = {
#   internet_gateways = {
#     "main" = {
#       name   = "example-igw"
#       vpc_id = "vpc-0123456789abcdef0"
#       tags = {
#         Environment = "example"
#       }
#     }
#   }
#   egress_only_internet_gateways = {
#     "main" = {
#       name   = "example-eigw"
#       vpc_id = "vpc-0123456789abcdef0"
#     }
#   }
# }

inputs = {
  internet_gateways             = {}
  egress_only_internet_gateways = {}
}
