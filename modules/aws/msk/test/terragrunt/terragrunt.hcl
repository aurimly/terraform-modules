terraform {
  source = "../../"
}

# Example inputs (commented). To validate against AWS, replace the inputs below
# with real values (needs AWS creds). terragrunt validate with empty maps
# needs no creds.
#
# inputs = {
#   configurations = {
#     "default" = {
#       name              = "example-default"
#       kafka_versions    = ["3.8.0"]
#       server_properties = "auto.create.topics.enable=false"
#     }
#   }
#   clusters = {
#     "events" = {
#       cluster_name           = "example-events"
#       kafka_version          = "3.8.0"
#       number_of_broker_nodes = 3
#       broker_node_group_info = {
#         client_subnets  = ["subnet-0123456789abcdef0", "subnet-0123456789abcdef1", "subnet-0123456789abcdef2"]
#         security_groups = ["sg-0123456789abcdef0"]
#         instance_type   = "kafka.m7g.large"
#       }
#       configuration_key = "default"
#     }
#   }
# }

inputs = {
  configurations      = {}
  clusters            = {}
  serverless_clusters = {}
}
