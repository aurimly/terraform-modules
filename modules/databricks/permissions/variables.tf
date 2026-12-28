variable "permissions" {
  description = "Map of authoritative Databricks workspace object permission sets (databricks_permissions) keyed by an arbitrary stable identifier. Supports JOB, CLUSTER and SQL_WAREHOUSE targets with canonical bare object IDs; job and warehouse ACLs must set exactly one explicit user or service principal IS_OWNER."
  type = map(object({
    object_type = string
    object_id   = string
    access_controls = map(object({
      principal_type   = string
      principal        = string
      permission_level = string
    }))
  }))
  default = {}

  validation {
    condition     = var.permissions == null ? false : alltrue([for k in keys(var.permissions) : length(trimspace(k)) > 0])
    error_message = "Permission map keys must be non-empty strings."
  }

  validation {
    condition = var.permissions == null ? false : alltrue([
      for p in values(var.permissions) :
      p == null ? false : (
        p.object_type == null ? false : contains(["JOB", "CLUSTER", "SQL_WAREHOUSE"], upper(p.object_type))
      )
    ])
    error_message = "object_type must be one of JOB, CLUSTER or SQL_WAREHOUSE (case-insensitive)."
  }

  validation {
    condition = var.permissions == null ? false : alltrue([
      for p in values(var.permissions) :
      p == null ? false : (
        p.object_type == null ? false : (
          p.object_id == null ? false : (
            upper(p.object_type) == "JOB" ? (
              can(regex("^[0-9]+$", p.object_id)) && (length(p.object_id) == 1 || !startswith(p.object_id, "0"))
              ) : (
              contains(["CLUSTER", "SQL_WAREHOUSE"], upper(p.object_type)) ? can(regex("^[A-Za-z0-9_-]+$", p.object_id)) : true
            )
          )
        )
      )
    ])
    error_message = "object_id must be a canonical bare ID: JOB is digits without redundant leading zeros; CLUSTER and SQL_WAREHOUSE match ^[A-Za-z0-9_-]+$. Slashes, whitespace and provider path prefixes are rejected."
  }

  validation {
    condition = var.permissions == null ? false : length([
      for p in values(var.permissions) :
      "${upper(p.object_type)}|${lower(p.object_id)}"
      if p == null ? false : (p.object_type == null ? false : p.object_id != null)
      ]) == length(distinct([
        for p in values(var.permissions) :
        "${upper(p.object_type)}|${lower(p.object_id)}"
        if p == null ? false : (p.object_type == null ? false : p.object_id != null)
    ]))
    error_message = "Duplicate effective permission targets are not allowed: each (object_type, object_id) pair may appear only once (type case-insensitive, ID case-folded)."
  }

  validation {
    condition = var.permissions == null ? false : alltrue([
      for p in values(var.permissions) :
      p == null ? false : (
        p.access_controls == null ? false : (
          length(p.access_controls) > 0 &&
          alltrue([for ak in keys(p.access_controls) : length(trimspace(ak)) > 0])
        )
      )
    ])
    error_message = "Each permission entry needs at least one access_controls entry with a non-empty map key."
  }

  validation {
    condition = var.permissions == null ? false : alltrue([
      for p in values(var.permissions) :
      p == null ? false : (
        p.object_type == null ? false : (
          p.access_controls == null ? false : alltrue([
            for a in values(p.access_controls) :
            a == null ? false : (
              a.principal_type == null ? false : (
                a.principal == null ? false : (
                  a.permission_level == null ? false : (
                    contains(["USER", "GROUP", "SERVICE_PRINCIPAL"], upper(a.principal_type)) &&
                    length(trimspace(a.principal)) > 0 &&
                    contains(
                      upper(p.object_type) == "JOB" ? ["CAN_VIEW", "CAN_MANAGE_RUN", "CAN_MANAGE", "IS_OWNER"] : (
                        upper(p.object_type) == "CLUSTER" ? ["CAN_ATTACH_TO", "CAN_RESTART", "CAN_MANAGE"] : (
                          upper(p.object_type) == "SQL_WAREHOUSE" ? ["CAN_USE", "CAN_MONITOR", "CAN_MANAGE", "CAN_VIEW", "IS_OWNER"] : []
                        )
                      ),
                      upper(a.permission_level)
                    ) &&
                    !(upper(a.permission_level) == "IS_OWNER" && upper(a.principal_type) == "GROUP")
                  )
                )
              )
            )
          ])
        )
      )
    ])
    error_message = "Each access_controls entry needs principal_type USER, GROUP or SERVICE_PRINCIPAL, a non-blank principal, and a permission_level valid for the target type. IS_OWNER is valid only for JOB and SQL_WAREHOUSE and cannot be assigned to a GROUP."
  }

  validation {
    condition = var.permissions == null ? false : alltrue([
      for p in values(var.permissions) :
      p == null ? false : (
        p.access_controls == null ? false : alltrue([
          for a in values(p.access_controls) :
          a == null ? false : (
            a.principal_type == null ? false : (
              a.principal == null ? false :
              !(upper(a.principal_type) == "GROUP" && lower(trimspace(a.principal)) == "admins")
            )
          )
        ])
      )
    ])
    error_message = "The admins group cannot be configured through databricks_permissions."
  }

  validation {
    condition = var.permissions == null ? false : alltrue([
      for p in values(var.permissions) :
      p == null ? false : (
        p.access_controls == null ? false : (
          length([
            for a in values(p.access_controls) :
            a == null ? "" : (a.principal_type == null ? "" : (a.principal == null ? "" : "${upper(a.principal_type)}|${lower(trimspace(a.principal))}"))
            ]) == length(distinct([
              for a in values(p.access_controls) :
              a == null ? "" : (a.principal_type == null ? "" : (a.principal == null ? "" : "${upper(a.principal_type)}|${lower(trimspace(a.principal))}"))
          ]))
        )
      )
    ])
    error_message = "Access control principals must be unique per target after normalizing kind and case-folded trimmed principal (even if levels differ)."
  }

  validation {
    condition = var.permissions == null ? false : alltrue([
      for p in values(var.permissions) :
      p == null ? false : (
        p.object_type == null ? false : (
          p.access_controls == null ? false : (
            length([
              for a in values(p.access_controls) :
              a if a == null ? false : (a.permission_level == null ? false : upper(a.permission_level) == "IS_OWNER")
              ]) == (
              contains(["JOB", "SQL_WAREHOUSE"], upper(p.object_type)) ? 1 : 0
            )
          )
        )
      )
    ])
    error_message = "JOB and SQL_WAREHOUSE targets must set exactly one explicit IS_OWNER access_control (user or service principal); CLUSTER targets must not set IS_OWNER. Missing ownership would let the provider inject the applying principal as owner."
  }
}
