terraform {
  source = "../../"
}

# Example inputs (commented). To validate against AWS, replace the inputs below
# with real values (needs AWS creds). terragrunt validate with an empty map
# needs no creds.
#
# inputs = {
#   task_definitions = {
#     "reports" = {
#       family = "example-reports"
#
#       container_definitions = jsonencode([
#         {
#           name  = "reports"
#           image = "example.ecr/reports:1.0.0"
#         }
#       ])
#
#       cpu    = 512
#       memory = 1024
#
#       volumes = {
#         "shared" = {
#           name = "shared"
#
#           efs_volume_configuration = {
#             file_system_id     = "fs-0123456789abcdef0"
#             transit_encryption = "ENABLED"
#
#             authorization_config = {
#               access_point_id = "fsap-0123456789abcdef0"
#               iam             = "ENABLED"
#             }
#           }
#         }
#       }
#
#       tags = { Environment = "example" }
#     }
#   }
# }

inputs = {
  task_definitions = {}
}
