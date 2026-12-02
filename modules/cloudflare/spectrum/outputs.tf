output "application_ids" {
  description = "Spectrum application IDs, keyed by key."
  value       = { for key, app in cloudflare_spectrum_application.applications : key => app.id }
}

output "application_dns_names" {
  description = "DNS name each application is served on, keyed by key."
  value       = { for key, app in cloudflare_spectrum_application.applications : key => app.dns.name }
}
