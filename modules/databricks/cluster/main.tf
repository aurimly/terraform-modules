terraform {
  required_providers {
    databricks = {
      source  = "databricks/databricks"
      version = ">= 1.52.0"
    }
  }
}

locals {
  clusters = {
    for k, c in var.clusters : k => merge(c, {
      data_security_mode = c.data_security_mode != null ? upper(c.data_security_mode) : null
      runtime_engine     = c.runtime_engine != null ? upper(c.runtime_engine) : null
      init_scripts = [
        for s in c.init_scripts : {
          type        = upper(s.type)
          destination = s.destination
        }
      ]
    })
  }
}

resource "databricks_cluster" "this" {
  for_each = local.clusters

  cluster_name                = each.value.cluster_name
  spark_version               = each.value.spark_version
  node_type_id                = each.value.node_type_id
  driver_node_type_id         = each.value.driver_node_type_id
  instance_pool_id            = each.value.instance_pool_id
  driver_instance_pool_id     = each.value.driver_instance_pool_id
  num_workers                 = each.value.num_workers
  autotermination_minutes     = each.value.autotermination_minutes
  data_security_mode          = each.value.data_security_mode
  single_user_name            = each.value.single_user_name
  runtime_engine              = each.value.runtime_engine
  policy_id                   = each.value.policy_id
  apply_policy_default_values = each.value.apply_policy_default_values
  custom_tags                 = length(each.value.custom_tags) > 0 ? each.value.custom_tags : null
  spark_conf                  = length(each.value.spark_conf) > 0 ? each.value.spark_conf : null
  spark_env_vars              = length(each.value.spark_env_vars) > 0 ? each.value.spark_env_vars : null
  no_wait                     = each.value.no_wait

  dynamic "autoscale" {
    for_each = each.value.autoscale != null ? [each.value.autoscale] : []

    content {
      min_workers = autoscale.value.min_workers
      max_workers = autoscale.value.max_workers
    }
  }

  dynamic "init_scripts" {
    for_each = each.value.init_scripts

    content {
      dynamic "volumes" {
        for_each = init_scripts.value.type == "VOLUMES" ? [init_scripts.value.destination] : []

        content {
          destination = volumes.value
        }
      }

      dynamic "workspace" {
        for_each = init_scripts.value.type == "WORKSPACE" ? [init_scripts.value.destination] : []

        content {
          destination = workspace.value
        }
      }

      dynamic "s3" {
        for_each = init_scripts.value.type == "S3" ? [init_scripts.value.destination] : []

        content {
          destination = s3.value
        }
      }

      dynamic "abfss" {
        for_each = init_scripts.value.type == "ABFSS" ? [init_scripts.value.destination] : []

        content {
          destination = abfss.value
        }
      }

      dynamic "gcs" {
        for_each = init_scripts.value.type == "GCS" ? [init_scripts.value.destination] : []

        content {
          destination = gcs.value
        }
      }
    }
  }
}
