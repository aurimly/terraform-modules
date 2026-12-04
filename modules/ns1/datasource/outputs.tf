output "datasource_ids" {
  description = "Map of datasource key => datasource ID. Use as a datafeed's `source_id`."
  value       = { for key, datasource in ns1_datasource.datasource : key => datasource.id }
}
