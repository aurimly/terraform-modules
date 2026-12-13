terraform {
  required_providers {
    databricks = {
      source  = "databricks/databricks"
      version = ">= 1.141.0"
    }
  }
}

locals {
  cluster_sizes = {
    "2X-SMALL" = "2X-Small"
    "X-SMALL"  = "X-Small"
    "SMALL"    = "Small"
    "MEDIUM"   = "Medium"
    "LARGE"    = "Large"
    "X-LARGE"  = "X-Large"
    "2X-LARGE" = "2X-Large"
    "3X-LARGE" = "3X-Large"
    "4X-LARGE" = "4X-Large"
    "5X-LARGE" = "5X-Large"
  }

  warehouses = {
    for k, w in var.warehouses : k => merge(w, {
      cluster_size         = lookup(local.cluster_sizes, upper(w.cluster_size), w.cluster_size)
      warehouse_type       = w.warehouse_type != null ? upper(w.warehouse_type) : null
      spot_instance_policy = w.spot_instance_policy != null ? upper(w.spot_instance_policy) : null
      channel              = w.channel != null ? upper(w.channel) : null
    })
  }
}

resource "databricks_sql_endpoint" "this" {
  for_each = local.warehouses

  name                      = each.value.name
  cluster_size              = each.value.cluster_size
  min_num_clusters          = each.value.min_num_clusters
  max_num_clusters          = each.value.max_num_clusters
  auto_stop_mins            = each.value.auto_stop_mins
  enable_photon             = each.value.enable_photon
  enable_serverless_compute = each.value.enable_serverless_compute
  warehouse_type            = each.value.warehouse_type
  spot_instance_policy      = each.value.spot_instance_policy
  no_wait                   = each.value.no_wait

  dynamic "channel" {
    for_each = each.value.channel != null ? [each.value.channel] : []

    content {
      name = channel.value
    }
  }

  dynamic "tags" {
    for_each = length(each.value.tags) > 0 ? [1] : []

    content {
      dynamic "custom_tags" {
        for_each = [for k in sort(keys(each.value.tags)) : { key = k, value = each.value.tags[k] }]

        content {
          key   = custom_tags.value.key
          value = custom_tags.value.value
        }
      }
    }
  }
}
