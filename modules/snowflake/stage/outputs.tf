output "stage_fully_qualified_names" {
  description = "Map of stage key => fully qualified name (quoted form). Use in COPY statements, external table locations (`@` + this value) and grants."
  value = merge(
    { for k, r in snowflake_stage_internal.internal : k => r.fully_qualified_name },
    { for k, r in snowflake_stage_external_s3.s3 : k => r.fully_qualified_name },
    { for k, r in snowflake_stage_external_azure.azure : k => r.fully_qualified_name },
    { for k, r in snowflake_stage_external_gcs.gcs : k => r.fully_qualified_name },
  )
}

output "stage_ids" {
  description = "Map of stage key => Terraform provider ID (quoted database.schema.name, used for imports)."
  value = merge(
    { for k, r in snowflake_stage_internal.internal : k => r.id },
    { for k, r in snowflake_stage_external_s3.s3 : k => r.id },
    { for k, r in snowflake_stage_external_azure.azure : k => r.id },
    { for k, r in snowflake_stage_external_gcs.gcs : k => r.id },
  )
}
