output "cluster_ids" {
  description = "Map of cluster key => Databricks cluster ID."
  value       = { for key, cluster in databricks_cluster.this : key => cluster.cluster_id }
}

output "cluster_urls" {
  description = "Map of cluster key => workspace URL of the cluster."
  value       = { for key, cluster in databricks_cluster.this : key => cluster.url }
}

output "cluster_states" {
  description = "Map of cluster key => current cluster state."
  value       = { for key, cluster in databricks_cluster.this : key => cluster.state }
}
