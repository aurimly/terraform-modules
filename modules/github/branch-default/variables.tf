variable "default_branches" {
  description = "Map of default branches keyed by repository name. One default branch exists per repository, so the key is the repository name rather than an arbitrary identifier."
  type = map(object({
    branch          = string
    rename          = optional(bool, false)
    wait_for_rename = optional(bool, false)
  }))

  validation {
    condition = alltrue([
      for repository in keys(var.default_branches) : can(regex("^[-a-zA-Z0-9_.]{1,100}$", repository))
    ])
    error_message = "Map keys are repository names: letters, digits, '-', '_' and '.', at most 100 characters."
  }

  validation {
    condition = alltrue([
      for entry in values(var.default_branches) : !entry.wait_for_rename || entry.rename
    ])
    error_message = "wait_for_rename only has an effect together with rename = true."
  }
}
