terraform {
  source = "../../"
}

# Example inputs (commented). To validate against Azure, replace the inputs
# below with real values (needs Azure creds; the provider config still needs
# an ARM_SUBSCRIPTION_ID). terragrunt validate with the sample inputs needs
# no Azure creds — nothing here calls the API.
#
# inputs = {
#   policy_definitions = {
#     "deny-public-ip" = {
#       name         = "example-deny-public-ip"
#       display_name = "Deny public IP addresses"
#       policy_rule = jsonencode({
#         "if"   = { field = "type", equals = "Microsoft.Network/publicIPAddresses" }
#         "then" = { effect = "Deny" }
#       })
#     }
#   }
#   policy_assignments = {
#     "platform-baseline" = {
#       name                  = "example-platform-base"
#       scope_type            = "management_group"
#       scope_id              = "/providers/Microsoft.Management/managementGroups/example-platform"
#       policy_definition_key = "deny-public-ip"
#     }
#   }
# }

inputs = {
  policy_definitions = {
    "deny-public-ip" = {
      name         = "example-deny-public-ip"
      display_name = "Deny public IP addresses"
      policy_rule = jsonencode({
        "if"   = { field = "type", equals = "Microsoft.Network/publicIPAddresses" }
        "then" = { effect = "Deny" }
      })
    }
  }
  policy_assignments = {
    "platform-baseline" = {
      name                  = "example-platform-base"
      scope_type            = "management_group"
      scope_id              = "/providers/Microsoft.Management/managementGroups/example-platform"
      policy_definition_key = "deny-public-ip"
    }
  }
}
