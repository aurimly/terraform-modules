output "trigger_ids" {
  description = "Cron trigger resource IDs (= the script names), keyed by key."
  value       = { for key, trigger in cloudflare_workers_cron_trigger.trigger : key => trigger.id }
}
