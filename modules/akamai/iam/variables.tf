variable "groups" {
  description = "Map of IAM groups keyed by an arbitrary stable identifier. parent_group_id is a raw parent group ID: in-module key nesting is not supported because a for_each resource cannot reference its own instances."
  type = map(object({
    name            = string
    parent_group_id = number
  }))
  default = {}

  validation {
    condition     = alltrue([for g in values(var.groups) : length(trimspace(g.name)) > 0])
    error_message = "Every group needs a non-blank name."
  }

  validation {
    condition     = alltrue([for g in values(var.groups) : g.parent_group_id > 0])
    error_message = "Every group needs a positive parent_group_id (the account root group ID for a top-level group)."
  }
}

variable "roles" {
  description = "Map of custom IAM roles keyed by an arbitrary stable identifier. granted_roles are raw role IDs: in-module key references are not possible on the same resource."
  type = map(object({
    name          = string
    description   = string
    granted_roles = optional(list(number), [])
  }))
  default = {}

  validation {
    condition     = alltrue([for r in values(var.roles) : length(trimspace(r.name)) > 0 && length(trimspace(r.description)) > 0])
    error_message = "Every role needs a non-blank name and description."
  }

  validation {
    condition     = alltrue([for r in values(var.roles) : alltrue([for id in r.granted_roles : id > 0])])
    error_message = "Every roles[*].granted_roles entry must be a positive role ID."
  }
}

variable "users" {
  description = "Map of IAM users keyed by an arbitrary stable identifier. Set exactly one of auth_grants (structured, with optional in-module group/role references) or auth_grants_json (raw escape hatch)."
  type = map(object({
    first_name = string
    last_name  = string
    email      = string
    country    = string
    phone      = optional(string)
    enable_tfa = optional(bool, false)
    enable_mfa = optional(bool, false)
    auth_grants = optional(list(object({
      group_key  = optional(string)
      group_id   = optional(number)
      role_key   = optional(string)
      role_id    = optional(number)
      is_blocked = optional(bool, false)
      sub_grants = optional(list(object({
        group_key  = optional(string)
        group_id   = optional(number)
        role_key   = optional(string)
        role_id    = optional(number)
        is_blocked = optional(bool, false)
      })))
    })))
    auth_grants_json   = optional(string)
    contact_type       = optional(string)
    job_title          = optional(string)
    time_zone          = optional(string)
    secondary_email    = optional(string)
    mobile_phone       = optional(string)
    address            = optional(string)
    city               = optional(string)
    state              = optional(string)
    zip_code           = optional(string)
    preferred_language = optional(string)
    session_timeout    = optional(number)
    lock               = optional(bool, false)
    password           = optional(string)
    user_notifications = optional(object({
      enable_email_notifications                = bool
      password_expiry                           = bool
      proactive                                 = list(string)
      upgrade                                   = list(string)
      api_client_credential_expiry_notification = optional(bool, false)
      new_user_notification                     = optional(bool, true)
    }))
  }))
  default = {}

  validation {
    condition = alltrue([
      for u in values(var.users) :
      length(trimspace(u.first_name)) > 0 &&
      length(trimspace(u.last_name)) > 0 &&
      length(trimspace(u.email)) > 0 &&
      length(trimspace(u.country)) > 0
    ])
    error_message = "Every user needs non-blank first_name, last_name, email, and country."
  }

  validation {
    condition     = alltrue([for u in values(var.users) : can(regex("@", u.email))])
    error_message = "Every users[*].email must contain @."
  }

  validation {
    condition     = alltrue([for u in values(var.users) : !(u.enable_tfa && u.enable_mfa)])
    error_message = "enable_tfa and enable_mfa are mutually exclusive (the provider errors on updates when both are true)."
  }

  validation {
    condition = alltrue([
      for u in values(var.users) :
      (u.auth_grants == null) != (u.auth_grants_json == null)
    ])
    error_message = "Every user must set exactly one of auth_grants or auth_grants_json."
  }

  validation {
    condition = alltrue([
      for u in values(var.users) :
      u.auth_grants == null || length(u.auth_grants) > 0
    ])
    error_message = "auth_grants must contain at least one grant when it is set."
  }

  validation {
    condition = alltrue([
      for u in values(var.users) :
      u.auth_grants_json == null || try(length(jsondecode(u.auth_grants_json)) > 0, false)
    ])
    error_message = "auth_grants_json must decode to a non-empty JSON value (the provider requires a JSON array of grants)."
  }

  validation {
    condition = alltrue([
      for u in values(var.users) :
      alltrue([
        for g in coalesce(u.auth_grants, []) : (
          ((g.group_key == null) != (g.group_id == null)) &&
          !(g.role_key != null && g.role_id != null) &&
          (g.group_key == null || contains(keys(var.groups), g.group_key)) &&
          (g.role_key == null || contains(keys(var.roles), g.role_key)) &&
          alltrue([
            for s in coalesce(g.sub_grants, []) : (
              ((s.group_key == null) != (s.group_id == null)) &&
              !(s.role_key != null && s.role_id != null) &&
              (s.group_key == null || contains(keys(var.groups), s.group_key)) &&
              (s.role_key == null || contains(keys(var.roles), s.role_key))
            )
          ])
        )
      ])
    ])
    error_message = "Every grant needs exactly one of group_key/group_id; role_key/role_id is optional and at most one; every key must name an entry of groups or roles."
  }

  validation {
    condition     = alltrue([for u in values(var.users) : u.session_timeout == null || u.session_timeout > 0])
    error_message = "users[*].session_timeout must be positive when set."
  }
}

variable "api_clients" {
  description = "Map of IAM API clients keyed by an arbitrary stable identifier. group_access and api_access are required by the provider; purge_options is required when all_accessible_apis is true and calls the IAM API at plan time when explicit groups are also set."
  type = map(object({
    client_name                = string
    client_type                = string
    authorized_users           = list(string)
    client_description         = optional(string)
    allow_account_switch       = optional(bool, false)
    can_auto_create_credential = optional(bool, false)
    notification_emails        = optional(list(string), [])
    lock                       = optional(bool, false)
    group_access = object({
      clone_authorized_user_groups = bool
      groups = optional(list(object({
        group_key = optional(string)
        group_id  = optional(number)
        role_key  = optional(string)
        role_id   = optional(number)
        sub_groups = optional(list(object({
          group_key = optional(string)
          group_id  = optional(number)
          role_key  = optional(string)
          role_id   = optional(number)
        })), [])
      })), [])
    })
    api_access = object({
      all_accessible_apis = bool
      apis = optional(list(object({
        api_id       = number
        access_level = string
      })), [])
    })
    purge_options = optional(object({
      can_purge_by_cache_tag = bool
      can_purge_by_cp_code   = bool
      cp_code_access = object({
        all_current_and_new_cp_codes = bool
        cp_codes                     = optional(list(number), [])
      })
    }))
    ip_acl = optional(object({
      cidr   = list(string)
      enable = bool
    }))
    credential = optional(object({
      description = optional(string)
      expires_on  = optional(string)
      status      = optional(string)
    }), {})
  }))
  default = {}

  validation {
    condition     = alltrue([for a in values(var.api_clients) : length(trimspace(a.client_name)) > 0])
    error_message = "Every API client needs a non-blank client_name."
  }

  validation {
    condition     = alltrue([for a in values(var.api_clients) : contains(["CLIENT", "USER_CLIENT"], a.client_type)])
    error_message = "api_clients[*].client_type must be CLIENT or USER_CLIENT."
  }

  validation {
    condition     = alltrue([for a in values(var.api_clients) : length(a.authorized_users) == 1])
    error_message = "api_clients[*].authorized_users must contain exactly one user name."
  }

  validation {
    condition = alltrue([
      for a in values(var.api_clients) :
      a.group_access.clone_authorized_user_groups ? length(a.group_access.groups) == 0 : length(a.group_access.groups) > 0
    ])
    error_message = "clone_authorized_user_groups = true requires an empty groups list; false requires at least one group."
  }

  validation {
    condition = alltrue([
      for a in values(var.api_clients) :
      alltrue([
        for g in a.group_access.groups : (
          ((g.group_key == null) != (g.group_id == null)) &&
          ((g.role_key == null) != (g.role_id == null)) &&
          (g.group_key == null || contains(keys(var.groups), g.group_key)) &&
          (g.role_key == null || contains(keys(var.roles), g.role_key)) &&
          alltrue([
            for s in coalesce(g.sub_groups, []) : (
              ((s.group_key == null) != (s.group_id == null)) &&
              ((s.role_key == null) != (s.role_id == null)) &&
              (s.group_key == null || contains(keys(var.groups), s.group_key)) &&
              (s.role_key == null || contains(keys(var.roles), s.role_key))
            )
          ])
        )
      ])
    ])
    error_message = "Every API-client group entry (including sub_groups) needs exactly one of group_key/group_id and exactly one of role_key/role_id; every key must name an entry of groups or roles."
  }

  validation {
    condition = alltrue([
      for a in values(var.api_clients) :
      a.api_access.all_accessible_apis ? length(a.api_access.apis) == 0 : length(a.api_access.apis) > 0
    ])
    error_message = "all_accessible_apis = true requires an empty apis list; false requires at least one API."
  }

  validation {
    condition = alltrue([
      for a in values(var.api_clients) :
      a.api_access.all_accessible_apis ? a.purge_options != null : true
    ])
    error_message = "all_accessible_apis = true requires purge_options (provider ValidateConfig)."
  }

  validation {
    condition = alltrue([
      for a in values(var.api_clients) :
      alltrue([for api in a.api_access.apis : contains(["READ-ONLY", "READ-WRITE", "CREDENTIAL-READ-ONLY", "CREDENTIAL-READ-WRITE"], api.access_level)])
    ])
    error_message = "api_clients[*].api_access.apis[*].access_level must be READ-ONLY, READ-WRITE, CREDENTIAL-READ-ONLY or CREDENTIAL-READ-WRITE."
  }

  validation {
    condition = alltrue([
      for a in values(var.api_clients) :
      a.purge_options == null || !a.purge_options.cp_code_access.all_current_and_new_cp_codes || length(a.purge_options.cp_code_access.cp_codes) == 0
    ])
    error_message = "purge_options.cp_code_access.cp_codes must be empty when all_current_and_new_cp_codes is true (set it false to scope purge to specific CP codes)."
  }

  validation {
    condition = alltrue([
      for a in values(var.api_clients) :
      a.credential.status == null || contains(["ACTIVE", "INACTIVE"], a.credential.status)
    ])
    error_message = "api_clients[*].credential.status must be ACTIVE or INACTIVE when set."
  }
}

variable "cidr_blocks" {
  description = "Map of IAM CIDR blocks keyed by an arbitrary stable identifier. The API accepts bare IPs and ranges; the module does not over-validate the value."
  type = map(object({
    cidr_block = string
    enabled    = bool
    comments   = optional(string)
  }))
  default = {}

  validation {
    condition     = alltrue([for c in values(var.cidr_blocks) : length(trimspace(c.cidr_block)) > 0])
    error_message = "Every cidr_blocks entry needs a non-blank cidr_block."
  }
}

variable "ip_allowlist" {
  description = "Account IP allowlist switch (singleton). Null leaves it unmanaged."
  type = object({
    enable = bool
  })
  default = null
}

variable "blocked_user_properties" {
  description = "Map of blocked-user property sets keyed by an arbitrary stable identifier. Set exactly one of user_key/identity_id and exactly one of group_key/group_id."
  type = map(object({
    user_key     = optional(string)
    identity_id  = optional(string)
    group_key    = optional(string)
    group_id     = optional(number)
    property_ids = list(number)
  }))
  default = {}

  validation {
    condition = alltrue([
      for b in values(var.blocked_user_properties) :
      (b.user_key == null) != (b.identity_id == null)
    ])
    error_message = "Each blocked_user_properties entry must set exactly one of user_key or identity_id."
  }

  validation {
    condition = alltrue([
      for b in values(var.blocked_user_properties) :
      (b.group_key == null) != (b.group_id == null)
    ])
    error_message = "Each blocked_user_properties entry must set exactly one of group_key or group_id."
  }

  validation {
    condition = alltrue([
      for b in values(var.blocked_user_properties) :
      b.user_key == null || contains(keys(var.users), b.user_key)
    ])
    error_message = "Every blocked_user_properties[*].user_key must name an entry of users."
  }

  validation {
    condition = alltrue([
      for b in values(var.blocked_user_properties) :
      b.group_key == null || contains(keys(var.groups), b.group_key)
    ])
    error_message = "Every blocked_user_properties[*].group_key must name an entry of groups."
  }

  validation {
    condition = alltrue([
      for b in values(var.blocked_user_properties) :
      length(b.property_ids) > 0 && alltrue([for id in b.property_ids : id > 0])
    ])
    error_message = "blocked_user_properties[*].property_ids must contain at least one positive property ID."
  }
}
