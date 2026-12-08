output "topics" {
  description = "Map of repository name => sorted topic list."
  value       = { for repository, entry in github_repository_topics.topics : repository => sort(tolist(entry.topics)) }
}

output "repository_names" {
  description = "Map of repository name => repository name set on GitHub."
  value       = { for repository, entry in github_repository_topics.topics : repository => entry.repository }
}
