variable "enrollments" {
  description = "Map of third-party (customer-managed certificate) enrollments keyed by an arbitrary unique identifier. The provider generates the CSR for you to sign, or excludes SANs from it when exclude_sans is true; the signed certificate is then deployed via CPS change management (change_management toggles staging+production deployment without the approval step). Applies poll until the change is verified (provider default timeout 60m)."

  type = map(object({
    common_name                           = string
    sans                                  = optional(list(string))
    secure_network                        = string
    sni_only                              = bool
    signature_algorithm                   = optional(string)
    certificate_chain_type                = optional(string)
    allow_duplicate_common_name           = optional(bool)
    acknowledge_pre_verification_warnings = optional(bool)
    acknowledge_deletion_warnings         = optional(bool)
    auto_approve_warnings                 = optional(list(string))
    change_management                     = optional(bool)
    exclude_sans                          = optional(bool)
    contract_id                           = string
    admin_contact = object({
      first_name       = string
      last_name        = string
      email            = string
      phone            = string
      title            = optional(string)
      organization     = optional(string)
      address_line_one = optional(string)
      address_line_two = optional(string)
      city             = optional(string)
      region           = optional(string)
      postal_code      = optional(string)
      country_code     = optional(string)
    })
    tech_contact = object({
      first_name       = string
      last_name        = string
      email            = string
      phone            = string
      title            = optional(string)
      organization     = optional(string)
      address_line_one = optional(string)
      address_line_two = optional(string)
      city             = optional(string)
      region           = optional(string)
      postal_code      = optional(string)
      country_code     = optional(string)
    })
    organization = object({
      name             = string
      phone            = string
      address_line_one = string
      address_line_two = optional(string)
      city             = string
      region           = string
      postal_code      = string
      country_code     = string
    })
    csr = object({
      country_code          = string
      city                  = string
      organization          = string
      organizational_unit   = optional(string)
      preferred_trust_chain = optional(string)
      state                 = optional(string)
    })
    network_configuration = object({
      geography               = string
      disallowed_tls_versions = optional(list(string))
      enable_for_all_sans     = optional(bool)
      dns_names               = optional(list(string))
      client_mutual_authentication = optional(object({
        send_ca_list_to_client = optional(bool)
        ocsp_enabled           = optional(bool)
        set_id                 = optional(string)
      }))
      must_have_ciphers = optional(string)
      ocsp_stapling     = optional(string)
      preferred_ciphers = optional(string)
      quic_enabled      = optional(bool)
    })
  }))

  validation {
    condition = alltrue([for e in var.enrollments :
      contains(["standard-tls", "enhanced-tls"], e.secure_network)
    ])
    error_message = "secure_network must be standard-tls or enhanced-tls."
  }

  validation {
    condition = alltrue([for e in var.enrollments :
      contains(["core", "china+core", "russia+core"], e.network_configuration.geography)
    ])
    error_message = "network_configuration.geography must be core, china+core or russia+core."
  }

  validation {
    condition = alltrue([for e in var.enrollments :
      e.certificate_chain_type == null || contains(["default", "symantec1kroot"], e.certificate_chain_type)
    ])
    error_message = "certificate_chain_type must be default or symantec1kroot."
  }

  validation {
    condition = alltrue([for e in var.enrollments :
      e.network_configuration.ocsp_stapling == null || contains(["on", "off", "not-set"], e.network_configuration.ocsp_stapling)
    ])
    error_message = "network_configuration.ocsp_stapling must be on, off or not-set."
  }

  validation {
    condition     = alltrue([for e in var.enrollments : length(trimspace(e.common_name)) > 0])
    error_message = "common_name must not be empty or whitespace."
  }

  validation {
    condition = alltrue([for e in var.enrollments :
      e.auto_approve_warnings == null || alltrue([for w in e.auto_approve_warnings : length(trimspace(w)) > 0])
    ])
    error_message = "auto_approve_warnings entries must not be empty or whitespace."
  }

  validation {
    condition = alltrue([for e in var.enrollments :
      e.csr.preferred_trust_chain == null
    ])
    error_message = "csr.preferred_trust_chain is a DV-only (Let's Encrypt) option and is rejected for third-party enrollments; it must stay unset."
  }

  validation {
    condition = alltrue([for e in var.enrollments :
      e.sni_only || (e.network_configuration.enable_for_all_sans == null && e.network_configuration.dns_names == null)
    ])
    error_message = "enable_for_all_sans and dns_names cannot be provided when sni_only is false."
  }

  validation {
    condition = alltrue([for e in var.enrollments :
      !(e.network_configuration.dns_names != null && e.network_configuration.enable_for_all_sans == true)
    ])
    error_message = "dns_names cannot be provided when enable_for_all_sans is true."
  }

  validation {
    condition = alltrue([for e in var.enrollments :
      e.network_configuration.enable_for_all_sans != false || e.network_configuration.dns_names != null
    ])
    error_message = "dns_names is required when enable_for_all_sans is false."
  }
}
