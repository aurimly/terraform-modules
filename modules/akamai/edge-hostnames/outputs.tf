output "edge_hostname_ids" {
  description = "Edge hostname IDs (ehn_-prefixed), keyed by key."
  value       = { for k, h in akamai_edge_hostname.edge_hostname : k => h.id }
}

output "edge_hostname_domains" {
  description = "Full edge hostname domains as stored by the provider, keyed by key — a bare prefix comes back with .edgesuite.net appended."
  value       = { for k, h in akamai_edge_hostname.edge_hostname : k => h.edge_hostname }
}
