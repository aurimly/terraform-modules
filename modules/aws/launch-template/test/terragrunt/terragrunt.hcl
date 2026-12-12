terraform {
  source = "../../"
}

# Example inputs (commented). To validate against AWS, replace the inputs below
# with real values (needs AWS creds). terragrunt validate with an empty map
# needs no creds.
#
# inputs = {
#   launch_templates = {
#     "web" = {
#       name_prefix   = "web-"
#       image_id      = "resolve:ssm:/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
#       instance_type = "t3.micro"
#       key_name      = "example-key"
#
#       vpc_security_group_ids = ["sg-0123456789abcdef0"]
#       user_data              = "#!/bin/bash\ndnf install -y httpd\n"
#
#       metadata_options = {
#         http_endpoint = "enabled"
#         http_tokens   = "required"
#       }
#
#       iam_instance_profile = {
#         name = "example-ec2-profile"
#       }
#
#       block_device_mappings = {
#         "/dev/xvda" = {
#           ebs = {
#             volume_size = 20
#             volume_type = "gp3"
#             encrypted   = true
#           }
#         }
#       }
#
#       tag_specifications = {
#         "instance" = {
#           resource_type = "instance"
#           tags          = { Role = "web" }
#         }
#       }
#
#       tags = {
#         Environment = "example"
#       }
#     }
#   }
# }

inputs = {
  launch_templates = {}
}
