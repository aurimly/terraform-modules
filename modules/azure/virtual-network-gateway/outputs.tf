output "gateway_ids" {
  description = "Virtual Network Gateway IDs, keyed by key. Wire into virtual-network-gateway-connection resources or BGP peers."
  value       = { for k, g in azurerm_virtual_network_gateway.gateway : k => g.id }
}
