terraform {
  source = "../../"
}

# Example inputs (commented). To validate against Azure, replace the inputs
# below with real values (needs Azure creds; the provider config still needs
# an ARM_SUBSCRIPTION_ID). terragrunt validate with the placeholder inputs
# needs no Azure creds — nothing here calls the API.
#
# inputs = {
#   scale_sets = {
#     "web" = {
#       os_type             = "Linux"
#       name                = "vmss-web-prod"
#       resource_group_name = "rg-web-prod"
#       location            = "westeurope"
#       sku                 = "Standard_B2s"
#       instances           = 3
#       admin_username      = "azureuser"
#       zones               = ["1", "2", "3"]
#       source_image_reference = {
#         publisher = "Canonical"
#         offer     = "ubuntu-24_04-lts"
#         sku       = "server"
#         version   = "latest"
#       }
#       os_disk = {
#         storage_account_type = "Premium_LRS"
#         caching              = "ReadOnly"
#       }
#       network_interfaces = [
#         {
#           name    = "vmss-web-nic"
#           primary = true
#           ip_configurations = [
#             {
#               name      = "web-ip"
#               subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-web-prod/providers/Microsoft.Network/virtualNetworks/vnet-web-prod/subnets/snet-web"
#             },
#           ]
#         },
#       ]
#       admin_ssh_keys = [
#         { public_key = "ssh-ed25519 AAAA...", username = "azureuser" },
#       ]
#     }
#   }
# }
