terraform {
  source = "../../"
}

# Example inputs (commented). To validate against Azure, replace the inputs
# below with real values (needs Azure creds; the provider config still needs
# an ARM_SUBSCRIPTION_ID). terragrunt validate with the sample inputs needs
# no Azure creds — nothing here calls the API.
#
# inputs = {
#   management_groups = {
#     "platform" = {
#       name         = "example-platform"
#       display_name = "Example Platform"
#     }
#     "platform-prod" = {
#       name                        = "example-platform-prod"
#       display_name                = "Example Platform Production"
#       parent_management_group_key = "platform"
#     }
#   }
#   subscription_associations = {
#     "platform-prod-sub" = {
#       subscription_id      = "12345678-1234-5678-9012-123456789012"
#       management_group_key = "platform-prod"
#     }
#   }
# }

inputs = {
  management_groups = {
    "platform" = {
      name         = "example-platform"
      display_name = "Example Platform"
    }
    "platform-prod" = {
      name                        = "example-platform-prod"
      display_name                = "Example Platform Production"
      parent_management_group_key = "platform"
    }
  }
  subscription_associations = {
    "platform-prod-sub" = {
      subscription_id      = "12345678-1234-5678-9012-123456789012"
      management_group_key = "platform-prod"
    }
  }
}
