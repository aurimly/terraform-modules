locals {
  namespace_ids = merge(
    { for k, n in aws_service_discovery_private_dns_namespace.namespace : k => n.id },
    { for k, n in aws_service_discovery_public_dns_namespace.namespace : k => n.id },
    { for k, n in aws_service_discovery_http_namespace.namespace : k => n.id },
  )

  service_namespace_ids = {
    for k, s in var.services :
    k => s.namespace_key != null ? try(local.namespace_ids[s.namespace_key], null) : (
      can(regex("^arn:", s.namespace_id)) ? element(split("/", s.namespace_id), 1) : s.namespace_id
    )
  }
}

resource "aws_service_discovery_private_dns_namespace" "namespace" {
  for_each = { for k, n in var.namespaces : k => n if n.type == "PRIVATE_DNS" }

  name        = each.value.name
  vpc         = each.value.vpc_id
  description = each.value.description

  tags = merge(each.value.tags, { Name = each.value.name })
}

resource "aws_service_discovery_public_dns_namespace" "namespace" {
  for_each = { for k, n in var.namespaces : k => n if n.type == "PUBLIC_DNS" }

  name        = each.value.name
  description = each.value.description

  tags = merge(each.value.tags, { Name = each.value.name })
}

resource "aws_service_discovery_http_namespace" "namespace" {
  for_each = { for k, n in var.namespaces : k => n if n.type == "HTTP" }

  name        = each.value.name
  description = each.value.description

  tags = merge(each.value.tags, { Name = each.value.name })
}

resource "aws_service_discovery_service" "service" {
  for_each = var.services

  name        = each.value.name
  description = each.value.description

  # HTTP namespaces are addressable only through the DiscoverInstances API:
  # top-level namespace_id plus type = HTTP. DNS namespaces carry their ID
  # inside dns_config instead.
  namespace_id = each.value.dns_config == null ? local.service_namespace_ids[each.key] : null
  type         = each.value.dns_config == null ? "HTTP" : null

  dynamic "dns_config" {
    for_each = each.value.dns_config != null ? [each.value.dns_config] : []

    content {
      namespace_id   = local.service_namespace_ids[each.key]
      routing_policy = dns_config.value.routing_policy

      dynamic "dns_records" {
        for_each = dns_config.value.dns_records

        content {
          ttl  = dns_records.value.ttl
          type = dns_records.value.type
        }
      }
    }
  }

  tags = merge(each.value.tags, { Name = each.value.name })
}
