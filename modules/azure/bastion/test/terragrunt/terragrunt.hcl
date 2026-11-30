terraform {
  source = "../../"
}

# Example inputs (commented). To validate against Azure, replace the inputs
# below with real values (needs Azure creds; the provider config still needs
# an ARM_SUBSCRIPTION_ID). terragrunt validate with the placeholder inputs
# needs no Azure creds — nothing here calls the API.
#
# inputs = {
#   bastions = {
#     "edge" = {
#       name                = "bas-hub-prod"
#       resource_group_name = "rg-hub-prod"
#       location            = "westeurope"
#       sku                 = "Standard"
#       scale_units         = 4
#       ip_configuration = {
#         name                 = "bastion-config"
#         subnet_id            = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub-prod/providers/Microsoft.Network/virtualNetworks/vnet-hub-prod/subnets/AzureBastionSubnet"
#         public_ip_address_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub-prod/providers/Microsoft.Network/publicIPAddresses/pip-bastion"
#       }
#     }
#   }
# }
