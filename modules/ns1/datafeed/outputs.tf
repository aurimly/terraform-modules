output "datafeed_ids" {
  description = "Map of datafeed key => feed ID."
  value       = { for key, datafeed in ns1_datafeed.datafeed : key => datafeed.id }
}
