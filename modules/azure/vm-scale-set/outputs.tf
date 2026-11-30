output "scale_set_ids" {
  description = "Scale set IDs, keyed by key (Linux and Windows entries both included)."
  value       = { for k, v in azurerm_linux_virtual_machine_scale_set.linux_scale_set : k => v.id }
}

output "windows_scale_set_ids" {
  description = "Windows scale set IDs, keyed by key."
  value       = { for k, v in azurerm_windows_virtual_machine_scale_set.windows_scale_set : k => v.id }
}

output "unique_ids" {
  description = "Provider-assigned unique IDs per scale set, keyed by key — used for VMSS-level identity references."
  value       = merge({ for k, v in azurerm_linux_virtual_machine_scale_set.linux_scale_set : k => v.unique_id }, { for k, v in azurerm_windows_virtual_machine_scale_set.windows_scale_set : k => v.unique_id })
}
