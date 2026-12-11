terraform {
  source = "../../"
}

# Example inputs (commented). To validate against AWS, replace the inputs below
# with real values (needs AWS creds). terragrunt validate with empty maps
# needs no creds.
#
# inputs = {
#   route_tables = {
#     "public" = {
#       name   = "example-rt-public"
#       vpc_id = "vpc-0123456789abcdef0"
#     }
#     "private-a" = {
#       name   = "example-rt-private-a"
#       vpc_id = "vpc-0123456789abcdef0"
#     }
#   }
#   routes = {
#     "public-default" = {
#       route_table_key        = "public"
#       destination_cidr_block = "0.0.0.0/0"
#       gateway_id             = "igw-0123456789abcdef0"
#     }
#     "private-a-nat" = {
#       route_table_key        = "private-a"
#       destination_cidr_block = "0.0.0.0/0"
#       nat_gateway_id         = "nat-0123456789abcdef0"
#     }
#     "private-a-ipv6" = {
#       route_table_key             = "private-a"
#       destination_ipv6_cidr_block = "::/0"
#       egress_only_gateway_id      = "eigw-0123456789abcdef0"
#     }
#   }
#   associations = {
#     "public-a" = {
#       route_table_key = "public"
#       subnet_id       = "subnet-0123456789abcdef0"
#     }
#     "private-a" = {
#       route_table_key = "private-a"
#       subnet_id       = "subnet-0123456789abcdef1"
#     }
#   }
# }

inputs = {
  route_tables                   = {}
  routes                         = {}
  associations                   = {}
  main_route_table_associations  = {}
  vpn_gateway_route_propagations = {}
}
