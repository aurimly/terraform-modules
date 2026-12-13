output "catalog_ids" {
  description = "Map of catalog key => provider ID (the catalog name)."
  value       = { for key, catalog in databricks_catalog.this : key => catalog.id }
}

output "catalog_metastore_ids" {
  description = "Map of catalog key => parent metastore ID."
  value       = { for key, catalog in databricks_catalog.this : key => catalog.metastore_id }
}

output "catalog_storage_locations" {
  description = "Map of catalog key => effective managed storage location."
  value       = { for key, catalog in databricks_catalog.this : key => catalog.storage_location }
}

output "schema_ids" {
  description = "Map of \"<catalog_key>/<schema_key>\" => provider ID (`<catalog>.<schema>`)."
  value       = { for key, schema in databricks_schema.this : key => schema.id }
}
