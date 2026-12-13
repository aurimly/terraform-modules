output "file_format_fully_qualified_names" {
  description = "Map of file format key => fully qualified name (quoted form). Pass to snowflake/stage's file_format.format_name, external table FORMAT_NAME clauses and grants."
  value = merge(
    { for k, r in snowflake_file_format_csv.csv : k => r.fully_qualified_name },
    { for k, r in snowflake_file_format_json.json : k => r.fully_qualified_name },
    { for k, r in snowflake_file_format_parquet.parquet : k => r.fully_qualified_name },
    { for k, r in snowflake_file_format_avro.avro : k => r.fully_qualified_name },
    { for k, r in snowflake_file_format_orc.orc : k => r.fully_qualified_name },
    { for k, r in snowflake_file_format_xml.xml : k => r.fully_qualified_name },
  )
}

output "file_format_ids" {
  description = "Map of file format key => Terraform provider ID (quoted database.schema.name, used for imports)."
  value = merge(
    { for k, r in snowflake_file_format_csv.csv : k => r.id },
    { for k, r in snowflake_file_format_json.json : k => r.id },
    { for k, r in snowflake_file_format_parquet.parquet : k => r.id },
    { for k, r in snowflake_file_format_avro.avro : k => r.id },
    { for k, r in snowflake_file_format_orc.orc : k => r.id },
    { for k, r in snowflake_file_format_xml.xml : k => r.id },
  )
}
