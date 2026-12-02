output "stream_ids" {
  description = "Datastream IDs, keyed by key."
  value       = { for k, s in akamai_datastream.stream : k => s.id }
}

output "stream_versions" {
  description = "Version of each stream, keyed by key."
  value       = { for k, s in akamai_datastream.stream : k => s.stream_version }
}

output "latest_versions" {
  description = "Latest activated version of each stream, keyed by key."
  value       = { for k, s in akamai_datastream.stream : k => s.latest_version }
}

output "papi_json" {
  description = "PAPI JSON for each stream — paste it into the datastream behavior of the matching property rule tree (pair with akamai/property), keyed by key."
  value       = { for k, s in akamai_datastream.stream : k => s.papi_json }
}
