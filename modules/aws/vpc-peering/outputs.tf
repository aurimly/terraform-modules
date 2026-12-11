output "connection_ids" {
  description = "Map of connection key => VPC peering connection ID (pcx-...)."
  value       = { for k, c in aws_vpc_peering_connection.connection : k => c.id }
}

output "connection_accept_statuses" {
  description = "Map of connection key => peering accept status (active, pending-acceptance, ...)."
  value       = { for k, c in aws_vpc_peering_connection.connection : k => c.accept_status }
}

output "accepter_ids" {
  description = "Map of accepter key => VPC peering connection ID (pcx-...)."
  value       = { for k, a in aws_vpc_peering_connection_accepter.accepter : k => a.id }
}

output "accepter_accept_statuses" {
  description = "Map of accepter key => peering accept status (active, pending-acceptance, ...)."
  value       = { for k, a in aws_vpc_peering_connection_accepter.accepter : k => a.accept_status }
}

output "accepter_vpc_ids" {
  description = "Map of accepter key => accepter-side local VPC ID."
  value       = { for k, a in aws_vpc_peering_connection_accepter.accepter : k => a.vpc_id }
}

output "accepter_peer_vpc_ids" {
  description = "Map of accepter key => requester-side VPC ID."
  value       = { for k, a in aws_vpc_peering_connection_accepter.accepter : k => a.peer_vpc_id }
}

output "accepter_peer_owner_ids" {
  description = "Map of accepter key => AWS account ID of the requester VPC."
  value       = { for k, a in aws_vpc_peering_connection_accepter.accepter : k => a.peer_owner_id }
}

output "accepter_peer_regions" {
  description = "Map of accepter key => AWS region of the accepter VPC (upstream aws_vpc_peering_connection_accepter.peer_region reports the accepter region, not the requester's)."
  value       = { for k, a in aws_vpc_peering_connection_accepter.accepter : k => a.peer_region }
}

output "options_ids" {
  description = "Map of options key => VPC peering connection options ID (same as the pcx-... ID)."
  value       = { for k, o in aws_vpc_peering_connection_options.options : k => o.id }
}
