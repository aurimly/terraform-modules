variable "grants" {
  description = "Map of authoritative Unity Catalog grant sets keyed by an arbitrary stable identifier. Each entry creates one databricks_grants resource for exactly one securable."
  type = map(object({
    securable_type = string
    securable      = string
    principals     = map(list(string))
  }))
  default = {}

  validation {
    condition     = alltrue([for k in keys(var.grants) : length(trimspace(k)) > 0])
    error_message = "Grant map keys must be non-empty strings."
  }

  validation {
    condition = alltrue([
      for g in values(var.grants) :
      contains([
        "METASTORE", "CATALOG", "SCHEMA", "TABLE", "VOLUME",
        "EXTERNAL_LOCATION", "STORAGE_CREDENTIAL", "SHARE", "RECIPIENT",
        "FUNCTION", "MODEL"
      ], upper(g.securable_type))
    ])
    error_message = "securable_type must be one of METASTORE, CATALOG, SCHEMA, TABLE, VOLUME, EXTERNAL_LOCATION, STORAGE_CREDENTIAL, SHARE, RECIPIENT, FUNCTION or MODEL."
  }

  validation {
    condition     = alltrue([for g in values(var.grants) : length(trimspace(g.securable)) > 0])
    error_message = "Each grant entry must set a non-empty securable name or ID."
  }

  validation {
    condition = alltrue([
      for g in values(var.grants) :
      length(g.principals) > 0 && alltrue([
        for principal, privileges in g.principals :
        length(trimspace(principal)) > 0 &&
        length(privileges) > 0 &&
        alltrue([for p in privileges : length(trimspace(p)) > 0])
      ])
    ])
    error_message = "Each grant entry needs at least one principal, and every principal needs at least one non-blank privilege."
  }

  validation {
    condition = alltrue([
      for g in values(var.grants) :
      length([for principal in keys(g.principals) : lower(trimspace(principal))]) == length(distinct([for principal in keys(g.principals) : lower(trimspace(principal))]))
    ])
    error_message = "Principals must be unique case-insensitively; the provider lowercases principals for set hashing."
  }

  validation {
    condition = alltrue([
      for g in values(var.grants) :
      alltrue([
        for principal, privileges in g.principals :
        length([for p in privileges : upper(replace(trimspace(p), " ", "_"))]) == length(distinct([for p in privileges : upper(replace(trimspace(p), " ", "_"))]))
      ])
    ])
    error_message = "Privileges must be unique after normalization (uppercase, spaces replaced with underscores)."
  }

  validation {
    condition = length([
      for g in values(var.grants) :
      "${upper(g.securable_type) == "MODEL" ? "FUNCTION" : upper(g.securable_type)}|${lower(trimspace(g.securable))}"
      ]) == length(distinct([
        for g in values(var.grants) :
        "${upper(g.securable_type) == "MODEL" ? "FUNCTION" : upper(g.securable_type)}|${lower(trimspace(g.securable))}"
    ]))
    error_message = "Two grants entries must not target the same effective securable; databricks_grants is authoritative and MODEL shares the FUNCTION API target."
  }
}
