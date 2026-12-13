output "vpc_link_ids" {
  description = "Map of VPC link key => link ID."
  value = merge(
    { for k, l in aws_api_gateway_vpc_link.rest : k => l.id },
    { for k, l in aws_apigatewayv2_vpc_link.http : k => l.id },
  )
}

output "vpc_link_arns" {
  description = "Map of VPC link key => link ARN."
  value = merge(
    { for k, l in aws_api_gateway_vpc_link.rest : k => l.arn },
    { for k, l in aws_apigatewayv2_vpc_link.http : k => l.arn },
  )
}

output "vpc_link_names" {
  description = "Map of VPC link key => link name."
  value = merge(
    { for k, l in aws_api_gateway_vpc_link.rest : k => l.name },
    { for k, l in aws_apigatewayv2_vpc_link.http : k => l.name },
  )
}
