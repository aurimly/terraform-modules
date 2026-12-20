output "volume_ids" {
  description = "Map of volume key => provider ID (the three-level full name `<catalog>.<schema>.<name>`)."
  value       = { for key, volume in databricks_volume.this : key => volume.id }
}

output "volume_paths" {
  description = "Map of volume key => Unity Catalog volume path (`/Volumes/<catalog>/<schema>/<name>`)."
  value       = { for key, volume in databricks_volume.this : key => volume.volume_path }
}
