locals {
  options_connection_ids = {
    for k, o in var.options : k => (
      o.connection_key != null
      ? try(aws_vpc_peering_connection.connection[o.connection_key].id, null)
      : o.accepter_key != null
      ? try(aws_vpc_peering_connection_accepter.accepter[o.accepter_key].id, null)
      : o.vpc_peering_connection_id
    )
  }
}

resource "aws_vpc_peering_connection" "connection" {
  for_each = var.connections

  vpc_id        = each.value.vpc_id
  peer_vpc_id   = each.value.peer_vpc_id
  peer_owner_id = each.value.peer_owner_id
  peer_region   = each.value.peer_region
  auto_accept   = each.value.auto_accept

  dynamic "requester" {
    for_each = each.value.requester != null ? [each.value.requester] : []

    content {
      allow_remote_vpc_dns_resolution = requester.value.allow_remote_vpc_dns_resolution
    }
  }

  dynamic "accepter" {
    for_each = each.value.accepter != null ? [each.value.accepter] : []

    content {
      allow_remote_vpc_dns_resolution = accepter.value.allow_remote_vpc_dns_resolution
    }
  }

  tags = merge(each.value.tags, { Name = each.value.name })
}

resource "aws_vpc_peering_connection_accepter" "accepter" {
  for_each = var.accepters

  vpc_peering_connection_id = each.value.vpc_peering_connection_id
  auto_accept               = each.value.auto_accept

  dynamic "accepter" {
    for_each = each.value.accepter != null ? [each.value.accepter] : []

    content {
      allow_remote_vpc_dns_resolution = accepter.value.allow_remote_vpc_dns_resolution
    }
  }

  dynamic "requester" {
    for_each = each.value.requester != null ? [each.value.requester] : []

    content {
      allow_remote_vpc_dns_resolution = requester.value.allow_remote_vpc_dns_resolution
    }
  }

  tags = merge(each.value.tags, each.value.name != null ? { Name = each.value.name } : {})
}

resource "aws_vpc_peering_connection_options" "options" {
  for_each = var.options

  vpc_peering_connection_id = local.options_connection_ids[each.key]

  dynamic "requester" {
    for_each = each.value.requester != null ? [each.value.requester] : []

    content {
      allow_remote_vpc_dns_resolution = requester.value.allow_remote_vpc_dns_resolution
    }
  }

  dynamic "accepter" {
    for_each = each.value.accepter != null ? [each.value.accepter] : []

    content {
      allow_remote_vpc_dns_resolution = accepter.value.allow_remote_vpc_dns_resolution
    }
  }

  lifecycle {
    precondition {
      condition     = each.value.connection_key == null ? true : contains(keys(var.connections), each.value.connection_key)
      error_message = "options \"${each.key}\": connection_key is not a key of the connections map."
    }

    precondition {
      condition     = each.value.accepter_key == null ? true : contains(keys(var.accepters), each.value.accepter_key)
      error_message = "options \"${each.key}\": accepter_key is not a key of the accepters map."
    }

    precondition {
      condition     = each.value.connection_key == null ? true : try(var.connections[each.value.connection_key].requester == null && var.connections[each.value.connection_key].accepter == null, true)
      error_message = "options \"${each.key}\": cannot combine standalone options with inline requester/accepter blocks on connections[\"${each.value.connection_key != null ? each.value.connection_key : ""}\"]."
    }

    precondition {
      condition     = each.value.accepter_key == null ? true : try(var.accepters[each.value.accepter_key].requester == null && var.accepters[each.value.accepter_key].accepter == null, true)
      error_message = "options \"${each.key}\": cannot combine standalone options with inline requester/accepter blocks on accepters[\"${each.value.accepter_key != null ? each.value.accepter_key : ""}\"]."
    }
  }
}
