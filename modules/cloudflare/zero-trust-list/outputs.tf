output "list_ids" {
  description = "List IDs, keyed by key. Feed into Gateway policy expressions (`$<LIST_UUID>`) or Access condition objects (`ip_list`, `email_list`)."
  value       = { for k, l in cloudflare_zero_trust_list.list : k => l.id }
}

output "list_item_counts" {
  description = "Item counts per list, keyed by key."
  value       = { for k, l in cloudflare_zero_trust_list.list : k => l.list_count }
}
