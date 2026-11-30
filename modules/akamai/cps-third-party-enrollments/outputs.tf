output "enrollment_ids" {
  description = "Enrollment IDs (numeric strings as stored), keyed by key. Use them as edge-hostnames' certificate and for property hostnames with CPS_MANAGED cert provisioning."
  value       = { for k, e in akamai_cps_third_party_enrollment.enrollment : k => e.id }
}
