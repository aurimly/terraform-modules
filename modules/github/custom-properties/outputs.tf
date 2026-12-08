output "property_names" {
  description = "Map of property key => organization property name."
  value       = { for key, property in github_organization_custom_properties.property : key => property.property_name }
}

output "repository_property_ids" {
  description = "Map of repository property key => assignment ID (<org>:<repo>:<property>)."
  value       = { for key, property in github_repository_custom_property.value : key => property.id }
}
