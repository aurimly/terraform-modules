output "domain_name" {
  description = "The GTM domain name managed by this module (scalar — the module owns one domain)."
  value       = akamai_gtm_domain.domain.name
}

output "datacenter_ids" {
  description = "Numeric datacenter IDs, keyed by key — the numbers external GTM objects and the consumer side need to reference datacenters."
  value       = { for k, d in akamai_gtm_datacenter.datacenter : k => d.datacenter_id }
}

output "property_ids" {
  description = "Property IDs (<domain>:<name>), keyed by key."
  value       = { for k, p in akamai_gtm_property.property : k => p.id }
}

output "resource_ids" {
  description = "Resource IDs (<domain>:<name>), keyed by key."
  value       = { for k, r in akamai_gtm_resource.gtm_resource : k => r.id }
}
