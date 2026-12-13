variable "integrations" {
  description = "Map of Snowflake storage integrations keyed by an arbitrary identifier. Each entry creates one snowflake_storage_integration_aws, snowflake_storage_integration_azure or snowflake_storage_integration_gcs, selected by provider."
  type = map(object({
    name                      = string
    provider                  = string
    enabled                   = optional(bool, true)
    storage_allowed_locations = list(string)
    storage_blocked_locations = optional(list(string))
    storage_aws_role_arn      = optional(string)
    storage_aws_external_id   = optional(string)
    storage_aws_object_acl    = optional(string)
    azure_tenant_id           = optional(string)
    use_privatelink_endpoint  = optional(bool)
    comment                   = optional(string)
  }))
  default = {}

  validation {
    condition = alltrue([
      for i in var.integrations :
      contains(["S3", "S3GOV", "S3CHINA", "AZURE", "GCS"], upper(i.provider))
    ])
    error_message = "provider must be one of S3, S3GOV, S3CHINA, AZURE or GCS (case-insensitive)."
  }

  validation {
    condition     = alltrue([for i in var.integrations : can(regex("^[^|.\"]+$", i.name))])
    error_message = "name must not contain \"|\", \" or . (provider limitation on integration identifiers; values with these characters don't survive apply and break imports)."
  }

  validation {
    condition     = alltrue([for i in var.integrations : length(i.storage_allowed_locations) > 0])
    error_message = "storage_allowed_locations must list at least one location — Snowflake requires an allowed-location list on every storage integration."
  }

  validation {
    condition = alltrue([
      for i in var.integrations :
      (!contains(["S3", "S3GOV", "S3CHINA"], upper(i.provider))) || i.storage_aws_role_arn != null
    ])
    error_message = "S3, S3GOV and S3CHINA integrations require storage_aws_role_arn (the IAM role granting access to the bucket)."
  }

  validation {
    condition = alltrue([
      for i in var.integrations : upper(i.provider) != "AZURE" || i.azure_tenant_id != null
    ])
    error_message = "AZURE integrations require azure_tenant_id (the Office 365 tenant owning the allowed and blocked storage accounts)."
  }

  validation {
    condition = alltrue([
      for i in var.integrations :
      i.storage_aws_role_arn == null && i.storage_aws_external_id == null && i.storage_aws_object_acl == null || contains(["S3", "S3GOV", "S3CHINA"], upper(i.provider))
    ])
    error_message = "storage_aws_role_arn, storage_aws_external_id and storage_aws_object_acl are only valid on S3, S3GOV and S3CHINA integrations."
  }

  validation {
    condition     = alltrue([for i in var.integrations : i.azure_tenant_id == null || upper(i.provider) == "AZURE"])
    error_message = "azure_tenant_id is only valid on AZURE integrations."
  }

  validation {
    condition = alltrue([
      for i in var.integrations : i.use_privatelink_endpoint == null || contains(["S3", "S3GOV", "S3CHINA", "AZURE"], upper(i.provider))
    ])
    error_message = "use_privatelink_endpoint is only supported on S3, S3GOV, S3CHINA and AZURE integrations — GCS integrations have no private-link setting."
  }

  validation {
    condition = alltrue(flatten([
      for i in var.integrations : [
        for l in concat(i.storage_allowed_locations, i.storage_blocked_locations == null ? [] : i.storage_blocked_locations) :
        startswith(l, upper(i.provider) == "AZURE" ? "azure://" : (upper(i.provider) == "GCS" ? "gcs://" : (upper(i.provider) == "S3GOV" ? "s3gov://" : (upper(i.provider) == "S3CHINA" ? "s3china://" : "s3://"))))
      ]
    ]))
    error_message = "storage locations must use the scheme of their provider: s3:// for S3, s3gov:// for S3GOV, s3china:// for S3CHINA, azure:// for AZURE, gcs:// for GCS."
  }

  validation {
    condition = alltrue(flatten([
      for key, i in var.integrations : [
        for other_key, n in var.integrations :
        key == other_key || upper(i.name) != upper(n.name)
      ]
    ]))
    error_message = "storage integration names must be unique across the account, case-insensitively — two entries sharing a name conflict at apply."
  }
}
