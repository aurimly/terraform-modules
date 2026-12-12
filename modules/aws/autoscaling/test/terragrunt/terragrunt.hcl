terraform {
  source = "../../"
}

# Example inputs (commented). To validate against AWS, replace the inputs below
# with real values (needs AWS creds). terragrunt validate with an empty map
# needs no creds.
#
# inputs = {
#   autoscaling_groups = {
#     "web" = {
#       name             = "example-web"
#       min_size         = 1
#       max_size         = 3
#       desired_capacity = 2
#
#       vpc_zone_identifier = ["subnet-0123456789abcdef0"]
#       launch_template = {
#         id      = "lt-0123456789abcdef0"
#         version = "$Default"
#       }
#
#       target_group_arns = ["arn:aws:elasticloadbalancing:eu-west-1:123456789012:targetgroup/example/0123456789abcdef"]
#       health_check_type = "ELB"
#
#       tags = { Environment = "example" }
#
#       policies = {
#         "cpu" = {
#           name        = "example-cpu"
#           policy_type = "TargetTrackingScaling"
#           target_tracking_configuration = {
#             target_value = 60
#             predefined_metric_specification = {
#               predefined_metric_type = "ASGAverageCPUUtilization"
#             }
#           }
#         }
#       }
#
#       schedules = {
#         "night" = {
#           scheduled_action_name = "example-night"
#           min_size              = 1
#           max_size              = 2
#           desired_capacity      = 1
#           recurrence            = "0 22 * * *"
#           time_zone             = "Europe/Madrid"
#         }
#       }
#
#       lifecycle_hooks = {
#         "launch" = {
#           name                 = "example-launch"
#           lifecycle_transition = "autoscaling:EC2_INSTANCE_LAUNCHING"
#           heartbeat_timeout    = 300
#           default_result       = "CONTINUE"
#         }
#       }
#     }
#   }
# }

inputs = {
  autoscaling_groups = {}
}
