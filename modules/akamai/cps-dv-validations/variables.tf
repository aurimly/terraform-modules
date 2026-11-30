variable "validations" {
  description = "Map of DV validation acknowledgements keyed by an arbitrary unique identifier. each entry acknowledges the Let's Encrypt challenges of the enrollment's pending change; apply only after the challenges (DNS or HTTP) are in place. sans must be set when the enrollment's SANs changed after the enrollment was applied."
  type = map(object({
    enrollment_id                          = number
    sans                                   = optional(list(string))
    acknowledge_post_verification_warnings = optional(bool)
  }))

  validation {
    condition     = alltrue([for v in var.validations : v.enrollment_id > 0])
    error_message = "enrollment_id must be a positive enrollment ID."
  }
}
