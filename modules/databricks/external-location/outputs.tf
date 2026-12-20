output "external_location_ids" {
  description = "Map of external location key => provider ID (the external location name)."
  value       = { for key, location in databricks_external_location.this : key => location.id }
}

output "external_location_credential_ids" {
  description = "Map of external location key => unique ID of the storage credential used by the location."
  value       = { for key, location in databricks_external_location.this : key => location.credential_id }
}

output "effective_enable_file_events" {
  description = "Map of external location key => effective managed file events state reported by the API (including workspace defaults)."
  value       = { for key, location in databricks_external_location.this : key => location.effective_enable_file_events }
}
