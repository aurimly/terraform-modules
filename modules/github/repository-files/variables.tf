variable "files" {
  description = "Map of repository files keyed by an arbitrary stable identifier (convention \"<repository>:<path>\"). The key is not sent to GitHub."
  type = map(object({
    repository          = string
    file                = string
    content             = string
    branch              = optional(string)
    commit_message      = optional(string)
    commit_author       = optional(string)
    commit_email        = optional(string)
    overwrite_on_create = optional(bool, false)
  }))

  validation {
    condition = alltrue([
      for entry in values(var.files) : can(regex("^[-a-zA-Z0-9_.]{1,100}$", entry.repository))
    ])
    error_message = "repository must be a valid GitHub repository name."
  }

  validation {
    condition = alltrue([
      for entry in values(var.files) : length(entry.file) > 0 && !startswith(entry.file, "/")
    ])
    error_message = "file must be a non-empty path that does not start with '/'."
  }

  validation {
    condition = alltrue([
      for entry in values(var.files) :
      (entry.commit_author == null) == (entry.commit_email == null)
    ])
    error_message = "Set both commit_author and commit_email, or neither."
  }

  validation {
    condition = length(distinct([
      for entry in values(var.files) : "${entry.repository}:${entry.branch != null ? entry.branch : ""}:${entry.file}"
    ])) == length(var.files)
    error_message = "The same repository, branch and file combination must not appear under two keys (a null branch means the default branch)."
  }
}
