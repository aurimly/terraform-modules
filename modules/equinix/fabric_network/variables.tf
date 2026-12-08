variable "networks" {
  description = "Map of Equinix Fabric networks keyed by an arbitrary unique identifier. Each entry creates one equinix_fabric_network (EVPLAN, EPLAN, IPWAN, EVPTREE or EPTREE). The network uuid is what fabric_connection consumes (NETWORK access point, network.uuid)."
  type = map(object({
    name  = string
    type  = string # EVPLAN, EPLAN, IPWAN, EVPTREE, EPTREE
    scope = string # REGIONAL, GLOBAL, LOCAL
    location = optional(object({
      ibx        = optional(string)
      metro_code = optional(string)
      metro_name = optional(string)
      region     = optional(string) # required when scope is REGIONAL
    }))
    project = object({
      project_id = string
    })
    notifications = list(object({
      type          = string # ALL, CONNECTION_APPROVAL, SALES_REP_NOTIFICATIONS, NOTIFICATIONS
      emails        = list(string)
      send_interval = optional(string)
    }))
  }))

  validation {
    condition     = alltrue([for n in var.networks : can(regex("^[a-zA-Z0-9_-]{1,24}$", n.name))])
    error_message = "name must be 1 to 24 characters, letters, digits, hyphens or underscores only."
  }

  validation {
    condition     = alltrue([for n in var.networks : contains(["EVPLAN", "EPLAN", "IPWAN", "EVPTREE", "EPTREE"], n.type)])
    error_message = "type must be one of EVPLAN, EPLAN, IPWAN, EVPTREE, EPTREE (case-sensitive)."
  }

  validation {
    condition     = alltrue([for n in var.networks : contains(["REGIONAL", "GLOBAL", "LOCAL"], n.scope)])
    error_message = "scope must be one of REGIONAL, GLOBAL, LOCAL (case-sensitive)."
  }

  validation {
    condition     = alltrue([for n in var.networks : n.scope != "REGIONAL" || (n.location != null && n.location.region != null)])
    error_message = "scope REGIONAL requires location.region."
  }

  validation {
    condition     = alltrue([for n in var.networks : length(n.project.project_id) > 0])
    error_message = "project.project_id must be a non-empty Equinix IAM project id."
  }

  validation {
    condition     = alltrue([for n in var.networks : length(n.notifications) > 0])
    error_message = "notifications must contain at least one entry (provider MinItems 1)."
  }

  validation {
    condition     = alltrue([for n in var.networks : alltrue([for t in n.notifications : contains(["ALL", "CONNECTION_APPROVAL", "SALES_REP_NOTIFICATIONS", "NOTIFICATIONS"], t.type)])])
    error_message = "notifications[].type must be one of ALL, CONNECTION_APPROVAL, SALES_REP_NOTIFICATIONS, NOTIFICATIONS (case-sensitive)."
  }

  validation {
    condition     = alltrue([for n in var.networks : alltrue([for e in n.notifications : alltrue([for m in e.emails : can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", m))])])])
    error_message = "notifications[].emails entries must look like email addresses."
  }
}
