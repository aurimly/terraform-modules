output "grant_ids" {
  description = "Map of grant key => provider ID (the field name and securable, e.g. catalog/analytics)."
  value       = { for key, grant in databricks_grants.this : key => grant.id }
}

output "grant_import_ids" {
  description = "Map of grant key => import ID in lowercase provider form (`<securable_type>/<name>`)."
  value       = { for key, grant in local.grants : key => "${lower(grant.securable_type)}/${grant.securable}" }
}

output "grant_targets" {
  description = "Map of grant key => the configured securable field and name."
  value = {
    for key, grant in local.grants : key => {
      type      = lower(grant.securable_type)
      securable = grant.securable
    }
  }
}
