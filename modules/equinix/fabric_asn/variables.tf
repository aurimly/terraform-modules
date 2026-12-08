variable "asns" {
  description = "Map of Equinix Fabric ASNs keyed by an arbitrary unique identifier. A PRIVATE_ASN is provisioned by Equinix in the given metro and range; a PUBLIC_ASN is registered by number and RIR region and stays PENDING until the signed ownership challenge is supplied via var.ownership_signatures. Everything except the signature is create-only (RequiresReplace): renaming a map key or changing any field destroys and recreates the ASN, dropping an assigned number."
  type = map(object({
    type = string # PUBLIC_ASN, PRIVATE_ASN
    project = object({
      project_id = string
    })
    number     = optional(number) # PUBLIC_ASN: the ASN to register; PRIVATE_ASN: leave unset (assigned by Equinix)
    rir_region = optional(string) # PUBLIC_ASN: AFRINIC, APNIC, ARIN, LACNIC, RIPE_NCC
    range      = optional(string) # PRIVATE_ASN: 16_BIT, 32_BIT
    location = optional(object({
      metro_code = string
    }))
    ownership_challenge_details = optional(object({
      type = string # RPKI, LOA
    }))
  }))

  validation {
    condition     = alltrue([for a in var.asns : contains(["PUBLIC_ASN", "PRIVATE_ASN"], a.type)])
    error_message = "type must be PUBLIC_ASN or PRIVATE_ASN (case-sensitive)."
  }

  validation {
    condition     = alltrue([for a in var.asns : a.type != "PUBLIC_ASN" || a.number != null])
    error_message = "PUBLIC_ASN requires number (the ASN to register)."
  }

  validation {
    condition     = alltrue([for a in var.asns : a.rir_region == null || contains(["AFRINIC", "APNIC", "ARIN", "LACNIC", "RIPE_NCC"], a.rir_region)])
    error_message = "rir_region must be one of AFRINIC, APNIC, ARIN, LACNIC, RIPE_NCC (case-sensitive)."
  }

  validation {
    condition     = alltrue([for a in var.asns : a.range == null || contains(["16_BIT", "32_BIT"], a.range)])
    error_message = "range must be 16_BIT or 32_BIT (case-sensitive)."
  }

  validation {
    condition     = alltrue([for a in var.asns : a.ownership_challenge_details == null || contains(["RPKI", "LOA"], a.ownership_challenge_details.type)])
    error_message = "ownership_challenge_details.type must be RPKI or LOA (case-sensitive)."
  }

  validation {
    condition     = alltrue([for a in var.asns : length(a.project.project_id) > 0])
    error_message = "project.project_id must be a non-empty Equinix IAM project id."
  }
}

variable "ownership_signatures" {
  description = "Map of ASN key => signed ownership challenge message (sensitive). Keys must match var.asns keys whose ownership_challenge_details is set. Sign the message from the ownership_challenge_messages output and pass it here; the ASN leaves the PENDING state on the next apply."
  type        = map(string)
  sensitive   = true
  default     = {}

  validation {
    condition     = alltrue([for k, s in var.ownership_signatures : contains(keys(var.asns), k) && var.asns[k].ownership_challenge_details != null])
    error_message = "every ownership_signatures key must reference an ASN entry whose ownership_challenge_details is set."
  }
}
