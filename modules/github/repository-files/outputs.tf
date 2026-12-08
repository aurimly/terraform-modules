output "file_paths" {
  description = "Map of file key => path in the repository."
  value       = { for key, file in github_repository_file.file : key => file.file }
}

output "commit_shas" {
  description = "Map of file key => SHA of the commit that last modified the file."
  value       = { for key, file in github_repository_file.file : key => file.commit_sha }
}

output "blob_shas" {
  description = "Map of file key => blob SHA of the file."
  value       = { for key, file in github_repository_file.file : key => file.sha }
}

output "refs" {
  description = "Map of file key => branch or ref the file was committed to."
  value       = { for key, file in github_repository_file.file : key => file.ref }
}
