terraform {
  required_version = ">= 1.9.0"

  required_providers {
    github = {
      source  = "integrations/github"
      version = ">= 6.9.0"
    }
  }
}

resource "github_organization_custom_properties" "property" {
  for_each = var.properties

  property_name      = each.key
  value_type         = each.value.value_type
  required           = each.value.required
  description        = each.value.description
  default_value      = each.value.default_value
  allowed_values     = each.value.allowed_values
  values_editable_by = each.value.values_editable_by
}

resource "github_repository_custom_property" "value" {
  for_each = var.repository_properties

  repository     = each.value.repository
  property_name  = try(github_organization_custom_properties.property[each.value.property_name].property_name, each.value.property_name)
  property_type  = each.value.property_type != null ? each.value.property_type : try(var.properties[each.value.property_name].value_type, null)
  property_value = each.value.property_value
}
