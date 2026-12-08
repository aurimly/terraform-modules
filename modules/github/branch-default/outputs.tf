output "default_branches" {
  description = "Map of repository name => configured default branch name."
  value       = { for repository, entry in github_branch_default.default_branch : repository => entry.branch }
}

output "repository_ids" {
  description = "Map of repository name => numeric GitHub repository ID."
  value       = { for repository, entry in github_branch_default.default_branch : repository => entry.repository_id }
}
