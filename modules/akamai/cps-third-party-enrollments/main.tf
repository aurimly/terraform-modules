terraform {
  required_providers {
    akamai = {
      source  = "akamai/akamai"
      version = ">= 12.0.0"
    }
  }
}

resource "akamai_cps_third_party_enrollment" "enrollment" {
  for_each = var.enrollments

  contract_id                           = each.value.contract_id
  common_name                           = each.value.common_name
  sans                                  = each.value.sans
  secure_network                        = each.value.secure_network
  sni_only                              = each.value.sni_only
  signature_algorithm                   = each.value.signature_algorithm
  certificate_chain_type                = each.value.certificate_chain_type
  allow_duplicate_common_name           = each.value.allow_duplicate_common_name
  acknowledge_pre_verification_warnings = each.value.acknowledge_pre_verification_warnings
  acknowledge_deletion_warnings         = each.value.acknowledge_deletion_warnings
  auto_approve_warnings                 = each.value.auto_approve_warnings
  change_management                     = each.value.change_management
  exclude_sans                          = each.value.exclude_sans

  admin_contact {
    first_name       = each.value.admin_contact.first_name
    last_name        = each.value.admin_contact.last_name
    email            = each.value.admin_contact.email
    phone            = each.value.admin_contact.phone
    title            = each.value.admin_contact.title
    organization     = each.value.admin_contact.organization
    address_line_one = each.value.admin_contact.address_line_one
    address_line_two = each.value.admin_contact.address_line_two
    city             = each.value.admin_contact.city
    region           = each.value.admin_contact.region
    postal_code      = each.value.admin_contact.postal_code
    country_code     = each.value.admin_contact.country_code
  }

  tech_contact {
    first_name       = each.value.tech_contact.first_name
    last_name        = each.value.tech_contact.last_name
    email            = each.value.tech_contact.email
    phone            = each.value.tech_contact.phone
    title            = each.value.tech_contact.title
    organization     = each.value.tech_contact.organization
    address_line_one = each.value.tech_contact.address_line_one
    address_line_two = each.value.tech_contact.address_line_two
    city             = each.value.tech_contact.city
    region           = each.value.tech_contact.region
    postal_code      = each.value.tech_contact.postal_code
    country_code     = each.value.tech_contact.country_code
  }

  organization {
    name             = each.value.organization.name
    phone            = each.value.organization.phone
    address_line_one = each.value.organization.address_line_one
    address_line_two = each.value.organization.address_line_two
    city             = each.value.organization.city
    region           = each.value.organization.region
    postal_code      = each.value.organization.postal_code
    country_code     = each.value.organization.country_code
  }

  csr {
    country_code          = each.value.csr.country_code
    city                  = each.value.csr.city
    organization          = each.value.csr.organization
    organizational_unit   = each.value.csr.organizational_unit
    preferred_trust_chain = each.value.csr.preferred_trust_chain
    state                 = each.value.csr.state
  }

  network_configuration {
    geography               = each.value.network_configuration.geography
    disallowed_tls_versions = each.value.network_configuration.disallowed_tls_versions
    enable_for_all_sans     = each.value.network_configuration.enable_for_all_sans
    dns_names               = each.value.network_configuration.dns_names
    must_have_ciphers       = each.value.network_configuration.must_have_ciphers
    ocsp_stapling           = each.value.network_configuration.ocsp_stapling
    preferred_ciphers       = each.value.network_configuration.preferred_ciphers
    quic_enabled            = each.value.network_configuration.quic_enabled

    dynamic "client_mutual_authentication" {
      for_each = each.value.network_configuration.client_mutual_authentication != null ? [each.value.network_configuration.client_mutual_authentication] : []
      content {
        send_ca_list_to_client = client_mutual_authentication.value.send_ca_list_to_client
        ocsp_enabled           = client_mutual_authentication.value.ocsp_enabled
        set_id                 = client_mutual_authentication.value.set_id
      }
    }
  }

  lifecycle {
    prevent_destroy = true
  }
}
