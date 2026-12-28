output "job_ids" {
  description = "Map of job key => numeric Databricks job ID (string form). Identification only; do not use to adopt existing jobs."
  value       = { for key, job in databricks_job.this : key => job.id }
}

output "job_urls" {
  description = "Map of job key => workspace URL derived by the provider for the job."
  value       = { for key, job in databricks_job.this : key => job.url }
}
