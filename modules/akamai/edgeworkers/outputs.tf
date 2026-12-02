output "edgeworker_ids" {
  description = "EdgeWorker IDs, keyed by key."
  value       = { for k, w in akamai_edgeworker.edgeworker : k => w.id }
}

output "edgeworker_versions" {
  description = "Latest uploaded EdgeWorker version per key — the version a configured activation points at."
  value       = { for k, w in akamai_edgeworker.edgeworker : k => w.version }
}

output "activation_ids" {
  description = "Activation id for entries with an activation, keyed by key. Activation status itself is read consumer-side (the provider exposes it through the EdgeWorkers activation data sources, not on this resource)."
  value       = { for k, a in akamai_edgeworkers_activation.activation : k => a.activation_id }
}

output "edgekv_namespaces" {
  description = "EdgeKV namespace names, keyed by key (the identifier EdgeWorker code addresses namespaces by)."
  value       = { for k, n in akamai_edgekv.namespace : k => n.namespace_name }
}

output "edgekv_group_item_counts" {
  description = "Number of items written per EdgeKV group item set, keyed by key."
  value       = { for k, g in var.edgekv_groups : k => length(g.items) }
}
