variable "metastores" {
  description = "Map of Unity Catalog metastores keyed by an arbitrary stable identifier. Each entry creates one databricks_metastore; optional assignments and a default storage credential are managed from the sibling maps."
  type = map(object({
    name                                              = string
    region                                            = optional(string)
    storage_root                                      = optional(string)
    owner                                             = optional(string)
    external_access_enabled                           = optional(bool)
    delta_sharing_scope                               = optional(string)
    delta_sharing_recipient_token_lifetime_in_seconds = optional(number)
    delta_sharing_organization_name                   = optional(string)
    force_destroy                                     = optional(bool, false)
    data_access = optional(object({
      name                      = string
      provider                  = string
      aws_iam_role_arn          = optional(string)
      azure_access_connector_id = optional(string)
      azure_managed_identity_id = optional(string)
      is_default                = optional(bool, true)
      read_only                 = optional(bool)
      force_destroy             = optional(bool, false)
    }))
  }))
  default = {}

  validation {
    condition     = alltrue([for k in keys(var.metastores) : length(trimspace(k)) > 0])
    error_message = "Metastore map keys must be non-empty strings; they are used to wire assignments and outputs."
  }

  validation {
    condition     = alltrue([for m in values(var.metastores) : length(trimspace(m.name)) > 0])
    error_message = "Each metastore must set a non-empty name."
  }

  validation {
    condition     = length([for m in values(var.metastores) : lower(m.name)]) == length(distinct([for m in values(var.metastores) : lower(m.name)]))
    error_message = "Metastore names must be unique case-insensitively."
  }

  validation {
    condition = alltrue([
      for m in values(var.metastores) :
      (m.region == null || length(trimspace(m.region)) > 0) &&
      (m.storage_root == null || length(trimspace(m.storage_root)) > 0) &&
      (m.owner == null || length(trimspace(m.owner)) > 0)
    ])
    error_message = "region, storage_root and owner must be non-blank when set. region is required by the account-level API but is left optional because the provider can infer it at workspace level."
  }

  validation {
    condition = alltrue([
      for m in values(var.metastores) :
      (m.delta_sharing_scope == null) == (m.delta_sharing_recipient_token_lifetime_in_seconds == null) &&
      (m.delta_sharing_scope == null || contains(["INTERNAL", "INTERNAL_AND_EXTERNAL"], upper(m.delta_sharing_scope))) &&
      (m.delta_sharing_recipient_token_lifetime_in_seconds == null || (
        m.delta_sharing_recipient_token_lifetime_in_seconds > 0 &&
        floor(m.delta_sharing_recipient_token_lifetime_in_seconds) == m.delta_sharing_recipient_token_lifetime_in_seconds
      ))
    ])
    error_message = "delta_sharing_scope and delta_sharing_recipient_token_lifetime_in_seconds must be set together (the provider declares reciprocal RequiredWith); the scope must be INTERNAL or INTERNAL_AND_EXTERNAL and the lifetime a positive whole number of seconds."
  }

  validation {
    condition = alltrue([
      for m in values(var.metastores) :
      m.data_access == null ? true : (
        contains(["AWS", "AZURE", "GCP"], upper(m.data_access.provider)) &&
        length(trimspace(m.data_access.name)) > 0 &&
        (upper(m.data_access.provider) != "AWS" || (m.data_access.aws_iam_role_arn != null && length(trimspace(m.data_access.aws_iam_role_arn)) > 0)) &&
        (upper(m.data_access.provider) != "AZURE" || (m.data_access.azure_access_connector_id != null && length(trimspace(m.data_access.azure_access_connector_id)) > 0)) &&
        (upper(m.data_access.provider) == "AWS" || m.data_access.aws_iam_role_arn == null) &&
        (upper(m.data_access.provider) == "AZURE" || (m.data_access.azure_access_connector_id == null && m.data_access.azure_managed_identity_id == null)) &&
        (m.data_access.azure_managed_identity_id == null || length(trimspace(m.data_access.azure_managed_identity_id)) > 0)
      )
    ])
    error_message = "data_access.provider must be AWS, AZURE or GCP. AWS needs aws_iam_role_arn and rejects both Azure fields; AZURE needs azure_access_connector_id, allows azure_managed_identity_id, and rejects the AWS field; GCP accepts none of the three declared credential fields. Only these fields are part of the object type."
  }
}

variable "assignments" {
  description = "Map of workspace assignments keyed by an arbitrary stable identifier. metastore_key must reference an entry in var.metastores; workspace_id is the numeric Databricks workspace ID."
  type = map(object({
    metastore_key = string
    workspace_id  = number
  }))
  default = {}

  validation {
    condition     = alltrue([for k in keys(var.assignments) : length(trimspace(k)) > 0])
    error_message = "Assignment map keys must be non-empty strings."
  }

  validation {
    condition     = alltrue([for a in values(var.assignments) : contains(keys(var.metastores), a.metastore_key)])
    error_message = "Every assignment.metastore_key must reference a key in var.metastores."
  }

  validation {
    condition = alltrue([
      for a in values(var.assignments) :
      a.workspace_id > 0 && floor(a.workspace_id) == a.workspace_id
    ])
    error_message = "workspace_id must be a positive whole number."
  }

  validation {
    condition     = length([for a in values(var.assignments) : a.workspace_id]) == length(distinct([for a in values(var.assignments) : a.workspace_id]))
    error_message = "A workspace can be assigned to only one metastore; workspace_id values must be unique across assignments."
  }
}
