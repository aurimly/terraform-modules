output "cp_code_ids" {
  description = "CP code IDs, keyed by key, as stored in state (numeric, the cpc_ prefix trimmed — prefix it back to cpc_<id> where a prefixed ID is expected)."
  value       = { for k, c in akamai_cp_code.cp_code : k => c.id }
}
