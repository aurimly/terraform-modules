variable "runner_groups" {
  description = "Map of organization runner groups keyed by an arbitrary stable identifier. The key is not sent to GitHub; hosted runners point at it with runner_group_key."
  type = map(object({
    name                       = string
    visibility                 = string
    allows_public_repositories = optional(bool, false)
    restricted_to_workflows    = optional(bool, false)
    selected_workflows         = optional(list(string))
    selected_repository_ids    = optional(list(number))
  }))
  default = {}

  validation {
    condition = alltrue([
      for entry in values(var.runner_groups) : contains(["all", "selected", "private"], entry.visibility)
    ])
    error_message = "visibility must be one of all, selected or private."
  }

  validation {
    condition = alltrue([
      for entry in values(var.runner_groups) :
      entry.selected_repository_ids == null || entry.visibility == "selected"
    ])
    error_message = "selected_repository_ids is only valid when visibility is selected."
  }

  validation {
    condition = alltrue([
      for entry in values(var.runner_groups) :
      entry.selected_workflows == null || entry.restricted_to_workflows
    ])
    error_message = "selected_workflows requires restricted_to_workflows = true."
  }

  validation {
    condition = alltrue([
      for entry in values(var.runner_groups) : can(regex("^[a-zA-Z0-9._-]{1,64}$", entry.name))
    ])
    error_message = "Runner group names must be 1-64 characters of letters, digits, '.', '_' or '-'."
  }
}

variable "hosted_runners" {
  description = "Map of GitHub-hosted (larger) runners keyed by an arbitrary stable identifier."
  type = map(object({
    name              = string
    size              = string
    runner_group_key  = optional(string)
    runner_group_id   = optional(number)
    maximum_runners   = optional(number)
    public_ip_enabled = optional(bool, false)
    image_version     = optional(string)
    image = object({
      id     = string
      source = optional(string, "github")
    })
    timeouts = optional(object({
      delete = optional(string)
    }))
  }))
  default = {}

  validation {
    condition = alltrue([
      for entry in values(var.hosted_runners) : can(regex("^[a-zA-Z0-9._-]{1,64}$", entry.name))
    ])
    error_message = "Hosted runner names must be 1-64 characters of letters, digits, '.', '_' or '-'."
  }

  validation {
    condition = alltrue([
      for entry in values(var.hosted_runners) : contains(["github", "partner", "custom"], entry.image.source)
    ])
    error_message = "image.source must be one of github, partner or custom."
  }

  validation {
    condition = alltrue([
      for entry in values(var.hosted_runners) :
      entry.maximum_runners == null ? true : entry.maximum_runners >= 1
    ])
    error_message = "maximum_runners must be at least 1 when set."
  }

  validation {
    condition = alltrue([
      for entry in values(var.hosted_runners) :
      (entry.runner_group_key == null) != (entry.runner_group_id == null)
    ])
    error_message = "Set exactly one of runner_group_key or runner_group_id per hosted runner."
  }

  validation {
    condition = alltrue([
      for entry in values(var.hosted_runners) :
      entry.runner_group_key == null ? true : contains(keys(var.runner_groups), entry.runner_group_key)
    ])
    error_message = "runner_group_key must reference a key in var.runner_groups."
  }
}
