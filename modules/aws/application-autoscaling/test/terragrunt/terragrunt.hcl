terraform {
  source = "../../"
}

# Example inputs (commented). To validate against AWS, replace the inputs below
# with real values (needs AWS creds). terragrunt validate with an empty map
# needs no creds.
#
# inputs = {
#   scalable_targets = {
#     "api" = {
#       min_capacity       = 1
#       max_capacity       = 10
#       service_namespace  = "ecs"
#       scalable_dimension = "ecs:service:DesiredCount"
#       resource_id        = "service/example-cluster/example-api"
#
#       policies = {
#         "cpu" = {
#           name = "example-cpu"
#
#           target_tracking_scaling_policy_configuration = {
#             target_value       = 60
#             scale_in_cooldown  = 300
#             scale_out_cooldown = 60
#
#             predefined_metric_specification = {
#               predefined_metric_type = "ECSServiceAverageCPUUtilization"
#             }
#           }
#         }
#       }
#
#       scheduled_actions = {
#         "night" = {
#           name     = "example-night"
#           schedule = "cron(0 22 * * ? *)"
#           timezone = "Europe/Madrid"
#
#           scalable_target_action = {
#             min_capacity = "1"
#             max_capacity = "2"
#           }
#         }
#       }
#
#       tags = { Environment = "example" }
#     }
#   }
# }

inputs = {
  scalable_targets = {}
}
