output "enrollment_ids" {
  description = "Enrollment IDs (numeric strings as stored), keyed by key. Use them as edge-hostnames' certificate and for the dv-validations module."
  value       = { for k, e in akamai_cps_dv_enrollment.enrollment : k => e.id }
}

output "dns_challenges" {
  description = "Pending DNS-01 validation challenges ({domain, full_path, response_body}), keyed by key. Populate while pending — validated challenges disappear from the output; only one challenge type (DNS or HTTP) needs completing per domain."
  value       = { for k, e in akamai_cps_dv_enrollment.enrollment : k => e.dns_challenges }
}

output "http_challenges" {
  description = "Pending HTTP-01 validation challenges ({domain, full_path, response_body}), keyed by key. Serve response_body at full_path while the challenge is pending."
  value       = { for k, e in akamai_cps_dv_enrollment.enrollment : k => e.http_challenges }
}
