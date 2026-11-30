terraform {
  source = "../../"
}

# Example inputs (commented). To validate against Azure, replace the inputs
# below with real values (needs Azure creds; the provider config still needs
# an ARM_SUBSCRIPTION_ID). terragrunt validate with the placeholder inputs
# needs no Azure creds — nothing here calls the API.
#
# inputs = {
#   gateways = {
#     "hub" = {
#       name                = "vng-hub-prod"
#       resource_group_name = "rg-hub-prod"
#       location            = "westeurope"
#       type                = "Vpn"
#       sku                 = "VpnGw2AZ"
#       active_active       = true
#       bgp_enabled         = true
#       ip_configurations = [
#         {
#           name                 = "primary"
#           subnet_id            = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub-prod/providers/Microsoft.Network/virtualNetworks/vnet-hub-prod/subnets/GatewaySubnet"
#           public_ip_address_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub-prod/providers/Microsoft.Network/publicIPAddresses/pip-vng-primary"
#         },
#         {
#           name                 = "secondary"
#           subnet_id            = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub-prod/providers/Microsoft.Network/virtualNetworks/vnet-hub-prod/subnets/GatewaySubnet"
#           public_ip_address_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub-prod/providers/Microsoft.Network/publicIPAddresses/pip-vng-secondary"
#         },
#       ]
#       bgp_settings = {
#         asn         = 65515
#         peer_weight = 50
#       }
#     }
#   }
# }
