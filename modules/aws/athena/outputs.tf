output "workgroup_ids" {
  description = "Map of workgroup key => workgroup name (the import ID)."
  value       = { for k, w in aws_athena_workgroup.workgroup : k => w.id }
}

output "workgroup_arns" {
  description = "Map of workgroup key => workgroup ARN."
  value       = { for k, w in aws_athena_workgroup.workgroup : k => w.arn }
}

output "workgroup_engine_versions" {
  description = "Map of workgroup key => effective engine version (resolved by Athena when `selected_engine_version` is AUTO)."
  value = {
    for k, w in aws_athena_workgroup.workgroup :
    k => try(w.configuration[0].engine_version[0].effective_engine_version, null)
  }
}

output "capacity_reservation_arns" {
  description = "Map of capacity reservation key => reservation ARN."
  value       = { for k, r in aws_athena_capacity_reservation.reservation : k => r.arn }
}

output "capacity_reservation_allocated_dpus" {
  description = "Map of capacity reservation key => allocated DPUs."
  value       = { for k, r in aws_athena_capacity_reservation.reservation : k => r.allocated_dpus }
}

output "named_query_ids" {
  description = "Map of named query key => named query ID."
  value       = { for k, q in aws_athena_named_query.query : k => q.id }
}
