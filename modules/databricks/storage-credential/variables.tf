variable "storage_credentials" {
  description = "Map of Unity Catalog storage credentials (databricks_storage_credential) keyed by an arbitrary stable identifier. Each entry creates one storage credential; provider selects the credential block."
  type = map(object({
    name                      = string
    provider                  = string
    aws_iam_role_arn          = optional(string)
    azure_access_connector_id = optional(string)
    azure_managed_identity_id = optional(string)
    comment                   = optional(string)
    owner                     = optional(string)
    read_only                 = optional(bool)
    skip_validation           = optional(bool)
    force_destroy             = optional(bool, false)
    force_update              = optional(bool, false)
    isolation_mode            = optional(string)
    metastore_id              = optional(string)
  }))
  default = {}

  validation {
    condition     = alltrue([for k in keys(var.storage_credentials) : length(trimspace(k)) > 0])
    error_message = "Storage credential map keys must be non-empty strings."
  }

  validation {
    condition     = alltrue([for c in values(var.storage_credentials) : length(trimspace(c.name)) > 0])
    error_message = "Each storage credential must set a non-empty name."
  }

  validation {
    condition     = length([for c in values(var.storage_credentials) : lower(trimspace(c.name))]) == length(distinct([for c in values(var.storage_credentials) : lower(trimspace(c.name))]))
    error_message = "Storage credential names must be unique case-insensitively; the name is the provider ID and must be unique within the metastore."
  }

  validation {
    condition = alltrue([
      for c in values(var.storage_credentials) :
      (c.owner == null ? true : length(trimspace(c.owner)) > 0) &&
      (c.metastore_id == null ? true : length(trimspace(c.metastore_id)) > 0) &&
      (c.isolation_mode == null ? true : contains(["ISOLATION_MODE_ISOLATED", "ISOLATION_MODE_OPEN"], upper(c.isolation_mode)))
    ])
    error_message = "owner and metastore_id must be non-blank when set; isolation_mode must be ISOLATION_MODE_ISOLATED or ISOLATION_MODE_OPEN (case-insensitive)."
  }

  validation {
    condition = alltrue([
      for c in values(var.storage_credentials) :
      c.provider == null ? false : (
        upper(c.provider) == "AWS" ? (
          (c.aws_iam_role_arn == null ? false : length(trimspace(c.aws_iam_role_arn)) > 0) &&
          c.azure_access_connector_id == null &&
          c.azure_managed_identity_id == null
          ) : (
          upper(c.provider) == "AZURE" ? (
            (c.azure_access_connector_id == null ? false : length(trimspace(c.azure_access_connector_id)) > 0) &&
            c.aws_iam_role_arn == null &&
            (c.azure_managed_identity_id == null ? true : length(trimspace(c.azure_managed_identity_id)) > 0)
            ) : (
            upper(c.provider) == "GCP" ? (
              c.aws_iam_role_arn == null && c.azure_access_connector_id == null && c.azure_managed_identity_id == null
            ) : false
          )
        )
      )
    ])
    error_message = "provider must be AWS, AZURE or GCP. AWS needs a non-blank aws_iam_role_arn and rejects Azure fields. AZURE needs a non-blank azure_access_connector_id, allows a non-blank azure_managed_identity_id, and rejects aws_iam_role_arn. GCP accepts none of the three credential fields."
  }
}
