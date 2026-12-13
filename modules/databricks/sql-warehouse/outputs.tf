output "warehouse_ids" {
  description = "Map of warehouse key => provider ID (endpoint ID)."
  value       = { for key, warehouse in databricks_sql_endpoint.this : key => warehouse.id }
}

output "jdbc_urls" {
  description = "Map of warehouse key => JDBC connection URL."
  value       = { for key, warehouse in databricks_sql_endpoint.this : key => warehouse.jdbc_url }
}

output "odbc_params" {
  description = "Map of warehouse key => first ODBC params object (hostname, path, port, protocol) or null when the API returns none."
  value       = { for key, warehouse in databricks_sql_endpoint.this : key => try(warehouse.odbc_params[0], null) }
}

output "warehouse_states" {
  description = "Map of warehouse key => current warehouse state."
  value       = { for key, warehouse in databricks_sql_endpoint.this : key => warehouse.state }
}
