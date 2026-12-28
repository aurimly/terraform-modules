output "scope_ids" {
  description = "Map of scope key => provider ID (the scope name)."
  value       = { for key, scope in databricks_secret_scope.this : key => scope.id }
}

output "scope_names" {
  description = "Map of scope key => secret scope name."
  value       = { for key, scope in databricks_secret_scope.this : key => scope.name }
}

output "acl_ids" {
  description = "Map of flattened `<scope_key>/<acl_key>` => ACL provider ID (`<scope_name>|||<principal>`)."
  value       = { for key, acl in databricks_secret_acl.this : key => acl.id }
}

output "secret_ids" {
  description = "Map of flattened `<scope_key>/<secret_key>` => secret provider ID (`<scope_name>|||<key>`)."
  value       = { for key, secret in databricks_secret.this : key => secret.id }
}

output "secret_config_references" {
  description = "Map of flattened `<scope_key>/<secret_key>` => Databricks secret reference (`{{secrets/<scope>/<key>}}`) for use in cluster/job configuration."
  value       = { for key, secret in databricks_secret.this : key => secret.config_reference }
}
