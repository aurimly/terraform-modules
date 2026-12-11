output "database_arns" {
  description = "Map of database key => Glue catalog database ARN."
  value       = { for k, d in aws_glue_catalog_database.database : k => d.arn }
}

output "database_ids" {
  description = "Map of database key => Glue catalog database ID (catalog ID and database name)."
  value       = { for k, d in aws_glue_catalog_database.database : k => d.id }
}

output "table_arns" {
  description = "Map of table key => Glue catalog table ARN."
  value       = { for k, t in aws_glue_catalog_table.table : k => t.arn }
}

output "crawler_arns" {
  description = "Map of crawler key => Glue crawler ARN."
  value       = { for k, c in aws_glue_crawler.crawler : k => c.arn }
}

output "job_arns" {
  description = "Map of job key => Glue job ARN."
  value       = { for k, j in aws_glue_job.job : k => j.arn }
}
