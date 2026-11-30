output "bastion_ids" {
  description = "Bastion host IDs, keyed by key."
  value       = { for k, b in azurerm_bastion_host.bastion : k => b.id }
}

output "bastion_dns_names" {
  description = "Bastion FQDNs, keyed by key."
  value       = { for k, b in azurerm_bastion_host.bastion : k => b.dns_name }
}
