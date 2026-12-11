output "configuration_arns" {
  description = "Map of configuration key => MSK configuration ARN."
  value       = { for k, c in aws_msk_configuration.configuration : k => c.arn }
}

output "configuration_latest_revisions" {
  description = "Map of configuration key => latest configuration revision."
  value       = { for k, c in aws_msk_configuration.configuration : k => c.latest_revision }
}

output "cluster_arns" {
  description = "Map of cluster key => MSK cluster ARN."
  value       = { for k, c in aws_msk_cluster.cluster : k => c.arn }
}

output "cluster_uuids" {
  description = "Map of cluster key => MSK cluster UUID."
  value       = { for k, c in aws_msk_cluster.cluster : k => c.cluster_uuid }
}

output "current_kafka_versions" {
  description = "Map of cluster key => current Apache Kafka version reported by MSK."
  value       = { for k, c in aws_msk_cluster.cluster : k => c.current_version }
}

output "bootstrap_brokers" {
  description = "Map of cluster key => plaintext bootstrap broker connection string."
  value       = { for k, c in aws_msk_cluster.cluster : k => c.bootstrap_brokers }
}

output "bootstrap_brokers_tls" {
  description = "Map of cluster key => TLS bootstrap broker connection string."
  value       = { for k, c in aws_msk_cluster.cluster : k => c.bootstrap_brokers_tls }
}

output "bootstrap_brokers_sasl_iam" {
  description = "Map of cluster key => SASL/IAM bootstrap broker connection string."
  value       = { for k, c in aws_msk_cluster.cluster : k => c.bootstrap_brokers_sasl_iam }
}

output "bootstrap_brokers_sasl_scram" {
  description = "Map of cluster key => SASL/SCRAM bootstrap broker connection string."
  value       = { for k, c in aws_msk_cluster.cluster : k => c.bootstrap_brokers_sasl_scram }
}

output "bootstrap_brokers_public_tls" {
  description = "Map of cluster key => public TLS bootstrap broker connection string."
  value       = { for k, c in aws_msk_cluster.cluster : k => c.bootstrap_brokers_public_tls }
}

output "bootstrap_brokers_public_sasl_iam" {
  description = "Map of cluster key => public SASL/IAM bootstrap broker connection string."
  value       = { for k, c in aws_msk_cluster.cluster : k => c.bootstrap_brokers_public_sasl_iam }
}

output "bootstrap_brokers_public_sasl_scram" {
  description = "Map of cluster key => public SASL/SCRAM bootstrap broker connection string."
  value       = { for k, c in aws_msk_cluster.cluster : k => c.bootstrap_brokers_public_sasl_scram }
}

output "bootstrap_brokers_tls_ipv6" {
  description = "Map of cluster key => IPv6 TLS bootstrap broker connection string."
  value       = { for k, c in aws_msk_cluster.cluster : k => c.bootstrap_brokers_tls_ipv6 }
}

output "bootstrap_brokers_sasl_iam_ipv6" {
  description = "Map of cluster key => IPv6 SASL/IAM bootstrap broker connection string."
  value       = { for k, c in aws_msk_cluster.cluster : k => c.bootstrap_brokers_sasl_iam_ipv6 }
}

output "bootstrap_brokers_sasl_scram_ipv6" {
  description = "Map of cluster key => IPv6 SASL/SCRAM bootstrap broker connection string."
  value       = { for k, c in aws_msk_cluster.cluster : k => c.bootstrap_brokers_sasl_scram_ipv6 }
}

output "zookeeper_connect_strings" {
  description = "Map of cluster key => ZooKeeper connection string (plaintext)."
  value       = { for k, c in aws_msk_cluster.cluster : k => c.zookeeper_connect_string }
}

output "serverless_cluster_arns" {
  description = "Map of serverless cluster key => ARN."
  value       = { for k, c in aws_msk_serverless_cluster.serverless : k => c.arn }
}

output "serverless_cluster_uuids" {
  description = "Map of serverless cluster key => cluster UUID."
  value       = { for k, c in aws_msk_serverless_cluster.serverless : k => c.cluster_uuid }
}

output "serverless_bootstrap_brokers_sasl_iam" {
  description = "Map of serverless cluster key => SASL/IAM bootstrap broker connection string."
  value       = { for k, c in aws_msk_serverless_cluster.serverless : k => c.bootstrap_brokers_sasl_iam }
}
