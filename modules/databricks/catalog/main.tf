terraform {
  required_providers {
    databricks = {
      source  = "databricks/databricks"
      version = ">= 1.92.0"
    }
  }
}

locals {
  catalogs = {
    for k, c in var.catalogs : k => merge(c, {
      isolation_mode                 = c.isolation_mode != null ? upper(c.isolation_mode) : null
      enable_predictive_optimization = c.enable_predictive_optimization != null ? upper(c.enable_predictive_optimization) : null
      schemas = {
        for sk, s in c.schemas : sk => merge(s, {
          enable_predictive_optimization = s.enable_predictive_optimization != null ? upper(s.enable_predictive_optimization) : null
        })
      }
    })
  }

  schemas = merge([
    for catalog_key, catalog in local.catalogs : {
      for schema_key, schema in catalog.schemas : "${catalog_key}/${schema_key}" => merge(schema, {
        catalog_key = catalog_key
      })
    }
  ]...)
}

resource "databricks_catalog" "this" {
  for_each = local.catalogs

  name                           = each.value.name
  comment                        = each.value.comment
  storage_root                   = each.value.storage_root
  owner                          = each.value.owner
  isolation_mode                 = each.value.isolation_mode
  enable_predictive_optimization = each.value.enable_predictive_optimization
  force_destroy                  = each.value.force_destroy
  properties                     = each.value.properties
}

resource "databricks_schema" "this" {
  for_each = local.schemas

  catalog_name                   = databricks_catalog.this[each.value.catalog_key].name
  name                           = each.value.name
  comment                        = each.value.comment
  storage_root                   = each.value.storage_root
  owner                          = each.value.owner
  enable_predictive_optimization = each.value.enable_predictive_optimization
  force_destroy                  = each.value.force_destroy
  properties                     = each.value.properties
}
