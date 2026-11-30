output "statuses" {
  description = "Change-management status of each validation's enrollment, keyed by key."
  value       = { for k, v in akamai_cps_dv_validation.validation : k => v.status }
}
