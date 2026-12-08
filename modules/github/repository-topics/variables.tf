variable "repository_topics" {
  description = "Map of repository topics keyed by repository name. One topics resource exists per repository, so the key is the repository name rather than an arbitrary identifier."
  type = map(object({
    topics = list(string)
  }))

  validation {
    condition = alltrue([
      for repository in keys(var.repository_topics) : can(regex("^[-a-zA-Z0-9_.]{1,100}$", repository))
    ])
    error_message = "Map keys are repository names: letters, digits, '-', '_' and '.', at most 100 characters."
  }

  validation {
    condition = alltrue([
      for entry in values(var.repository_topics) : alltrue([
        for topic in entry.topics : can(regex("^[a-z0-9][a-z0-9-]{0,49}$", topic))
      ])
    ])
    error_message = "Each topic must be lowercase letters, digits or hyphens, start with a letter or digit, and be at most 50 characters."
  }

  validation {
    condition = alltrue([
      for entry in values(var.repository_topics) :
      length(entry.topics) == length(distinct(entry.topics)) && length(entry.topics) <= 20
    ])
    error_message = "Topics must be unique and at most 20 per repository (GitHub's topic cap)."
  }
}
