output "namespace_ids" {
  description = "Map of namespace key => namespace ID."
  value = merge(
    { for k, n in aws_service_discovery_private_dns_namespace.namespace : k => n.id },
    { for k, n in aws_service_discovery_public_dns_namespace.namespace : k => n.id },
    { for k, n in aws_service_discovery_http_namespace.namespace : k => n.id },
  )
}

output "namespace_arns" {
  description = "Map of namespace key => namespace ARN."
  value = merge(
    { for k, n in aws_service_discovery_private_dns_namespace.namespace : k => n.arn },
    { for k, n in aws_service_discovery_public_dns_namespace.namespace : k => n.arn },
    { for k, n in aws_service_discovery_http_namespace.namespace : k => n.arn },
  )
}

output "hosted_zone_ids" {
  description = "Map of private/public DNS namespace key => Route 53 hosted zone ID."
  value = merge(
    { for k, n in aws_service_discovery_private_dns_namespace.namespace : k => n.hosted_zone },
    { for k, n in aws_service_discovery_public_dns_namespace.namespace : k => n.hosted_zone },
  )
}

output "service_ids" {
  description = "Map of service key => Cloud Map service ID."
  value       = { for k, s in aws_service_discovery_service.service : k => s.id }
}

output "service_arns" {
  description = "Map of service key => Cloud Map service ARN (feed aws/ecs-service service_registries)."
  value       = { for k, s in aws_service_discovery_service.service : k => s.arn }
}
