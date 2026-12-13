terraform {
  source = "../../"
}

# Example inputs (commented). To validate against AWS, replace the inputs below
# with real values (needs AWS creds). terragrunt validate with an empty map
# needs no creds.
#
# inputs = {
#   capacity_providers = {
#     "ecs" = {
#       name = "example-ecs"
#
#       auto_scaling_group_provider = {
#         auto_scaling_group_arn         = "arn:aws:autoscaling:eu-west-1:123456789012:autoScalingGroup:01234567-89ab-cdef-0123-456789abcdef:autoScalingGroupName/example-ecs"
#         managed_draining               = "ENABLED"
#         managed_termination_protection = "ENABLED"
#
#         managed_scaling = {
#           status                    = "ENABLED"
#           minimum_scaling_step_size = 1
#           maximum_scaling_step_size = 10
#           target_capacity           = 80
#           instance_warmup_period    = 120
#         }
#       }
#
#       tags = { Environment = "example" }
#     }
#   }
# }

inputs = {
  capacity_providers = {}
}
