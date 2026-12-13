resource "aws_api_gateway_vpc_link" "rest" {
  for_each = local.rest_links

  name        = each.value.name
  description = each.value.description
  target_arns = each.value.target_arns

  tags = merge(each.value.tags, { Name = each.value.name })
}

resource "aws_apigatewayv2_vpc_link" "http" {
  for_each = local.http_links

  name               = each.value.name
  subnet_ids         = each.value.subnet_ids
  security_group_ids = each.value.security_group_ids

  tags = merge(each.value.tags, { Name = each.value.name })
}
