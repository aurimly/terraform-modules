variable "installations" {
  description = "Map of GitHub App installation repository selections keyed by arbitrary stable identifier. Keys are not installation IDs and are not sent to GitHub; installation_id is. Each resource manages the authoritative selected repository set for one installation."
  type = map(object({
    installation_id       = string
    selected_repositories = list(string)
  }))
  default = {}

  validation {
    condition = alltrue([
      for entry in values(var.installations) : can(regex("^[1-9][0-9]*$", entry.installation_id))
    ])
    error_message = "Each installation_id must be a canonical positive decimal GitHub App installation ID (digits with no leading zeros)."
  }

  validation {
    condition = alltrue([
      for entry in values(var.installations) : length(entry.selected_repositories) > 0
    ])
    error_message = "Each installation must list at least one selected repository (GitHub does not allow removing the last repository from an installation)."
  }

  validation {
    condition = alltrue([
      for entry in values(var.installations) : alltrue([
        for repository in entry.selected_repositories : can(regex("^[-a-zA-Z0-9_.]{1,100}$", repository))
      ])
    ])
    error_message = "Repository names must be 1-100 characters of letters, digits, '-', '_' and '.'."
  }

  validation {
    condition = alltrue([
      for entry in values(var.installations) :
      length(distinct([for repository in entry.selected_repositories : lower(repository)])) == length(entry.selected_repositories)
    ])
    error_message = "Each installation must not list duplicate repository names (GitHub identifies repositories case-insensitively)."
  }

  validation {
    condition     = length(distinct([for entry in values(var.installations) : entry.installation_id])) == length(var.installations)
    error_message = "Each installation_id must appear under only one map key (each installation gets one authoritative repositories resource)."
  }
}
