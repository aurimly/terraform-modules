terraform {
  source = "../../"
}

# Example inputs (commented). To validate against Equinix, replace the inputs
# below with real values (needs Equinix creds). terragrunt validate with an
# empty map needs no creds.
#
# inputs = {
#   route_filters = {
#     "onprem-inbound-v4" = {
#       name = "example-rf-v4"
#       type = "BGP_IPv4_PREFIX_FILTER"
#       project = {
#         project_id = "123456789012345"
#       }
#     },
#   }
#   rules = {
#     "branch-a" = {
#       filter_key   = "onprem-inbound-v4"
#       name         = "example-branch-a"
#       prefix       = "192.168.0.0/24"
#       prefix_match = "orlonger"
#     },
#   }
#   connection_attachments = {
#     "fcr-inbound" = {
#       filter_key    = "onprem-inbound-v4"
#       connection_id = "87654321-4321-4321-4321-210987654321"
#       direction     = "INBOUND"
#     },
#   }
# }

inputs = {
  route_filters          = {}
  rules                  = {}
  connection_attachments = {}
}
