output "connection_ids" {
  description = "Map of connection key => provider ID (`<metastore_id>|<full_name>`)."
  value       = { for key, connection in databricks_connection.this : key => connection.id }
}

output "connection_full_names" {
  description = "Map of connection key => full name (`<name>` for metastore-level connections, `<catalog>.<schema>.<name>` for schema-level connections)."
  value       = { for key, connection in databricks_connection.this : key => connection.full_name }
}

output "connection_unique_ids" {
  description = "Map of connection key => Databricks unique connection ID."
  value       = { for key, connection in databricks_connection.this : key => connection.connection_id }
}

output "connection_urls" {
  description = "Map of connection key => URL derived by the API from the configured options."
  value       = { for key, connection in databricks_connection.this : key => connection.url }
}
