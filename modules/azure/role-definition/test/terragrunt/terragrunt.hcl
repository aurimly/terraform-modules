terraform {
  source = "../../"
}

# Example inputs (commented). To validate against Azure, replace the inputs
# below with real values (needs Azure creds; the provider config still needs
# an ARM_SUBSCRIPTION_ID). terragrunt validate with the sample inputs needs
# no Azure creds — nothing here calls the API.
#
# inputs = {
#   role_definitions = {
#     "platform-reader" = {
#       name        = "example-platform-reader"
#       scope       = "/subscriptions/00000000-0000-0000-0000-000000000000"
#       description = "Read access to platform resource groups"
#       permissions = [
#         {
#           actions = ["Microsoft.Resources/subscriptions/resourceGroups/read"]
#         }
#       ]
#     }
#   }
# }

inputs = {
  role_definitions = {
    "platform-reader" = {
      name        = "example-platform-reader"
      scope       = "/subscriptions/00000000-0000-0000-0000-000000000000"
      description = "Read access to platform resource groups"
      permissions = [
        {
          actions = [
            "Microsoft.Resources/subscriptions/resourceGroups/read",
            "Microsoft.Network/virtualNetworks/read",
          ]
        }
      ]
      assignable_scopes = ["/subscriptions/00000000-0000-0000-0000-000000000000"]
    }
  }
}
