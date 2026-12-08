variable "repository_secrets" {
  description = "Map of repository Dependabot secrets keyed by an arbitrary stable identifier (convention \"<repository>:<SECRET_NAME>\"). The key is not sent to GitHub."
  type = map(object({
    repository      = string
    secret_name     = string
    value           = optional(string)
    value_encrypted = optional(string)
    key_id          = optional(string)
  }))
  default = {}

  validation {
    condition = alltrue([
      for entry in values(var.repository_secrets) :
      (entry.value == null) != (entry.value_encrypted == null)
    ])
    error_message = "Set exactly one of value or value_encrypted per repository secret."
  }

  validation {
    condition = alltrue([
      for entry in values(var.repository_secrets) :
      (entry.value_encrypted == null) == (entry.key_id == null)
    ])
    error_message = "key_id is required with value_encrypted and must be null with value."
  }

  validation {
    condition = alltrue([
      for entry in values(var.repository_secrets) :
      entry.value_encrypted == null || can(base64decode(entry.value_encrypted))
    ])
    error_message = "value_encrypted must be a base64-encoded string."
  }

  validation {
    condition = alltrue([
      for entry in values(var.repository_secrets) : can(regex("^[A-Za-z_][A-Za-z0-9_]*$", entry.secret_name))
    ])
    error_message = "secret_name must contain letters, digits or underscores and must not start with a digit."
  }

  validation {
    condition = alltrue([
      for entry in values(var.repository_secrets) : can(regex("^[-a-zA-Z0-9_.]{1,100}$", entry.repository))
    ])
    error_message = "repository must be a valid GitHub repository name."
  }

  validation {
    condition = length(distinct([
      for entry in values(var.repository_secrets) : "${entry.repository}:${entry.secret_name}"
    ])) == length(var.repository_secrets)
    error_message = "The same repository secret must not appear under two keys."
  }
}

variable "organization_secrets" {
  description = "Map of organization Dependabot secrets keyed by secret name."
  type = map(object({
    value                   = optional(string)
    value_encrypted         = optional(string)
    key_id                  = optional(string)
    visibility              = string
    selected_repository_ids = optional(list(number))
  }))
  default = {}

  validation {
    condition = alltrue([
      for entry in values(var.organization_secrets) : contains(["all", "private", "selected"], entry.visibility)
    ])
    error_message = "visibility must be one of all, private or selected."
  }

  validation {
    condition = alltrue([
      for entry in values(var.organization_secrets) :
      (entry.visibility == "selected") == (entry.selected_repository_ids != null)
    ])
    error_message = "selected_repository_ids is required when visibility is selected and must be null otherwise."
  }

  validation {
    condition = alltrue([
      for entry in values(var.organization_secrets) :
      (entry.value == null) != (entry.value_encrypted == null)
    ])
    error_message = "Set exactly one of value or value_encrypted per organization secret."
  }

  validation {
    condition = alltrue([
      for entry in values(var.organization_secrets) :
      (entry.value_encrypted == null) == (entry.key_id == null)
    ])
    error_message = "key_id is required with value_encrypted and must be null with value."
  }

  validation {
    condition = alltrue([
      for entry in values(var.organization_secrets) :
      entry.value_encrypted == null || can(base64decode(entry.value_encrypted))
    ])
    error_message = "value_encrypted must be a base64-encoded string."
  }

  validation {
    condition = alltrue([
      for name in keys(var.organization_secrets) : can(regex("^[A-Za-z_][A-Za-z0-9_]*$", name))
    ])
    error_message = "secret names must contain letters, digits or underscores and must not start with a digit."
  }
}
