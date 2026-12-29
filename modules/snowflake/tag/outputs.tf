output "tag_fully_qualified_names" {
  description = "Map of tag key => fully qualified name (quoted form). Use in tag associations, grants and policy references."
  value       = { for k, t in snowflake_tag.tag : k => t.fully_qualified_name }
}

output "tag_ids" {
  description = "Map of tag key => Terraform provider ID (used for imports)."
  value       = { for k, t in snowflake_tag.tag : k => t.id }
}

output "tag_association_ids" {
  description = "Map of association key => Terraform provider ID (\"db\".\"schema\".\"tag\"|TAG_VALUE|OBJECT_TYPE)."
  value       = { for k, a in snowflake_tag_association.association : k => a.id }
}
