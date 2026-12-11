terraform {
  source = "../../"
}

# Example inputs (commented). To validate against AWS, replace the inputs below
# with real values (needs AWS creds). terragrunt validate with empty maps
# needs no creds.
#
# inputs = {
#   connections = {
#     "app-to-shared" = {
#       name        = "example-app-to-shared"
#       vpc_id      = "vpc-0123456789abcdef0"
#       peer_vpc_id = "vpc-0123456789abcdef1"
#       auto_accept = true
#       requester = {
#         allow_remote_vpc_dns_resolution = true
#       }
#       accepter = {
#         allow_remote_vpc_dns_resolution = true
#       }
#     }
#   }
#   accepters = {
#     "from-remote" = {
#       name                      = "example-from-remote"
#       vpc_peering_connection_id = "pcx-0123456789abcdef0"
#       auto_accept               = true
#       accepter = {
#         allow_remote_vpc_dns_resolution = true
#       }
#     }
#   }
#   options = {
#     "to-remote" = {
#       vpc_peering_connection_id = "pcx-0123456789abcdef1"
#       requester = {
#         allow_remote_vpc_dns_resolution = true
#       }
#     }
#   }
# }

inputs = {
  connections = {}
  accepters   = {}
  options     = {}
}
