output "internet_gateway_ids" {
  description = "Map of IGW key => Internet Gateway ID (igw-...)."
  value       = { for k, g in aws_internet_gateway.igw : k => g.id }
}

output "internet_gateway_arns" {
  description = "Map of IGW key => Internet Gateway ARN."
  value       = { for k, g in aws_internet_gateway.igw : k => g.arn }
}

output "internet_gateway_owner_ids" {
  description = "Map of IGW key => AWS account ID that owns the Internet Gateway."
  value       = { for k, g in aws_internet_gateway.igw : k => g.owner_id }
}

output "egress_only_internet_gateway_ids" {
  description = "Map of EIGW key => Egress-Only Internet Gateway ID (eigw-...)."
  value       = { for k, g in aws_egress_only_internet_gateway.eigw : k => g.id }
}
