output "site_ids" {
  description = "Map of site key => Web Analytics site identifier."
  value       = { for key, site in cloudflare_web_analytics_site.site : key => site.id }
}

output "site_tags" {
  description = "Map of site key => Web Analytics site tag (the site identifier used in API paths)."
  value       = { for key, site in cloudflare_web_analytics_site.site : key => site.site_tag }
}

output "site_tokens" {
  description = "Map of site key => public client-side beacon token (not sensitive)."
  value       = { for key, site in cloudflare_web_analytics_site.site : key => site.site_token }
}

output "ruleset_ids" {
  description = "Map of site key => attached Web Analytics ruleset ID, or null when no ruleset is present. Useful for attaching cloudflare_web_analytics_rule outside this module."
  value       = { for key, site in cloudflare_web_analytics_site.site : key => try(site.ruleset.id, null) }
}
