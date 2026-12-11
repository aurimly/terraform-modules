terraform {
  source = "../../"
}

# Example inputs (commented). To validate against AWS, replace the inputs below
# with real values (needs AWS creds). terragrunt validate with empty maps
# needs no creds.
#
# inputs = {
#   workgroups = {
#     "analytics" = {
#       name = "example-analytics"
#       configuration = {
#         enforce_workgroup_configuration    = true
#         publish_cloudwatch_metrics_enabled = true
#         result_configuration = {
#           output_location = "s3://example-athena-results/"
#           encryption_configuration = {
#             encryption_option = "SSE_S3"
#           }
#         }
#       }
#     }
#   }
#   named_queries = {
#     "daily-counts" = {
#       name          = "example-daily-counts"
#       database      = "example_catalog"
#       query         = "SELECT count(*) FROM events"
#       workgroup_key = "analytics"
#     }
#   }
# }

inputs = {
  workgroups            = {}
  capacity_reservations = {}
  named_queries         = {}
}
