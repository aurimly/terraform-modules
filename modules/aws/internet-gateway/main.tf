resource "aws_internet_gateway" "igw" {
  for_each = var.internet_gateways

  vpc_id = each.value.vpc_id

  tags = merge(each.value.tags, { Name = each.value.name })
}

resource "aws_egress_only_internet_gateway" "eigw" {
  for_each = var.egress_only_internet_gateways

  vpc_id = each.value.vpc_id

  tags = merge(each.value.tags, { Name = each.value.name })
}
