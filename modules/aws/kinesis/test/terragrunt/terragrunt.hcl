terraform {
  source = "../../"
}

# Example inputs (commented). To validate against AWS, replace the inputs below
# with real values (needs AWS creds). terragrunt validate with empty maps
# needs no creds.
#
# inputs = {
#   streams = {
#     "events" = {
#       name             = "example-events"
#       stream_mode      = "ON_DEMAND"
#       retention_period = 48
#       shard_level_metrics = [
#         "IncomingBytes",
#         "OutgoingBytes",
#       ]
#     }
#   }
#   stream_consumers = {
#     "analytics" = {
#       name       = "example-analytics"
#       stream_key = "events"
#     }
#   }
# }

inputs = {
  streams          = {}
  stream_consumers = {}
}
