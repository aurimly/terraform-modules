output "security_integration_fully_qualified_names" {
  description = "Map of security integration key => fully qualified name (quoted form)."
  value = merge(
    { for k, r in snowflake_saml2_integration.saml2 : k => r.fully_qualified_name },
    { for k, r in snowflake_scim_integration.scim : k => r.fully_qualified_name },
    { for k, r in snowflake_oauth_integration_for_custom_clients.oauth_custom : k => r.fully_qualified_name },
    { for k, r in snowflake_oauth_integration_for_partner_applications.oauth_partner : k => r.fully_qualified_name },
    { for k, r in snowflake_external_oauth_integration.external_oauth : k => r.fully_qualified_name },
  )
}

output "security_integration_names" {
  description = "Map of security integration key => integration name."
  value = merge(
    { for k, r in snowflake_saml2_integration.saml2 : k => r.name },
    { for k, r in snowflake_scim_integration.scim : k => r.name },
    { for k, r in snowflake_oauth_integration_for_custom_clients.oauth_custom : k => r.name },
    { for k, r in snowflake_oauth_integration_for_partner_applications.oauth_partner : k => r.name },
    { for k, r in snowflake_external_oauth_integration.external_oauth : k => r.name },
  )
}

output "security_integration_ids" {
  description = "Map of security integration key => Terraform provider ID (used for imports)."
  value = merge(
    { for k, r in snowflake_saml2_integration.saml2 : k => r.id },
    { for k, r in snowflake_scim_integration.scim : k => r.id },
    { for k, r in snowflake_oauth_integration_for_custom_clients.oauth_custom : k => r.id },
    { for k, r in snowflake_oauth_integration_for_partner_applications.oauth_partner : k => r.id },
    { for k, r in snowflake_external_oauth_integration.external_oauth : k => r.id },
  )
}
