output "route_table_ids" {
  description = "Map of route table key => route table ID (rtb-...)."
  value       = { for k, rt in aws_route_table.rt : k => rt.id }
}

output "route_table_arns" {
  description = "Map of route table key => route table ARN."
  value       = { for k, rt in aws_route_table.rt : k => rt.arn }
}

output "route_table_owner_ids" {
  description = "Map of route table key => AWS account ID that owns the route table."
  value       = { for k, rt in aws_route_table.rt : k => rt.owner_id }
}

output "route_ids" {
  description = "Map of route key => route identifier (r-rtb-...) managed by aws_route."
  value       = { for k, r in aws_route.route : k => r.id }
}

output "association_ids" {
  description = "Map of association key => route table association ID (rtbassoc-...)."
  value       = { for k, a in aws_route_table_association.association : k => a.id }
}

output "main_route_table_association_ids" {
  description = "Map of main association key => main route table association ID (rtbassoc-...)."
  value       = { for k, m in aws_main_route_table_association.main : k => m.id }
}

output "main_route_table_original_ids" {
  description = "Map of main association key => ID of the VPC's original main route table restored on destroy."
  value       = { for k, m in aws_main_route_table_association.main : k => m.original_route_table_id }
}

output "vpn_gateway_route_propagation_ids" {
  description = "Map of propagation key => VGW route propagation resource ID."
  value       = { for k, p in aws_vpn_gateway_route_propagation.propagation : k => p.id }
}
