terraform {
  required_providers {
    snowflake = {
      source  = "snowflakedb/snowflake"
      version = ">= 2.23.0"
    }
  }
}

locals {
  tag_association_tag_ids = {
    for k, a in var.tag_associations :
    k => a.tag_key != null ? snowflake_tag.tag[a.tag_key].fully_qualified_name : a.tag_id
  }
}

resource "snowflake_tag" "tag" {
  for_each = var.tags

  database               = each.value.database
  schema                 = each.value.schema
  name                   = each.value.name
  comment                = each.value.comment
  ordered_allowed_values = each.value.ordered_allowed_values
  no_allowed_values      = each.value.no_allowed_values
  propagate              = each.value.propagate
  masking_policies       = each.value.masking_policies

  dynamic "on_conflict" {
    for_each = each.value.on_conflict != null ? [each.value.on_conflict] : []
    content {
      allowed_values_sequence = on_conflict.value.allowed_values_sequence == true ? true : null
      custom_value            = on_conflict.value.custom_value
    }
  }
}

resource "snowflake_tag_association" "association" {
  for_each = var.tag_associations

  object_identifiers = each.value.object_identifiers
  object_type        = each.value.object_type
  tag_id             = local.tag_association_tag_ids[each.key]
  tag_value          = each.value.tag_value
  skip_validation    = each.value.skip_validation
}
