output "permission_ids" {
  description = "Map of permission key => provider ID (canonical import path: /jobs/<id>, /clusters/<id>, or /sql/warehouses/<id>). Identifiers for import/reference only; never pass these paths back as object_id."
  value       = { for key, permission in databricks_permissions.this : key => permission.id }
}
