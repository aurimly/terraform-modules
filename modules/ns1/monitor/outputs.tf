output "monitor_ids" {
  description = "Map of monitor key => monitoring job ID. Use as the `jobid` config value of an `nsone_monitoring` datafeed."
  value       = { for key, monitor in ns1_monitoringjob.monitor : key => monitor.id }
}

output "monitor_job_types" {
  description = "Map of monitor key => job type."
  value       = { for key, monitor in ns1_monitoringjob.monitor : key => monitor.job_type }
}
