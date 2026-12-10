terraform {
  required_version = ">= 1.9.0"

  required_providers {
    akamai = {
      source  = "akamai/akamai"
      version = ">= 12.0.0"
    }
  }
}

resource "akamai_iam_group" "group" {
  for_each = var.groups

  name            = each.value.name
  parent_group_id = each.value.parent_group_id
}

resource "akamai_iam_role" "role" {
  for_each = var.roles

  name          = each.value.name
  description   = each.value.description
  granted_roles = toset(each.value.granted_roles)
}

resource "akamai_iam_user" "user" {
  for_each = var.users

  first_name = each.value.first_name
  last_name  = each.value.last_name
  email      = each.value.email
  country    = each.value.country
  phone      = each.value.phone
  enable_tfa = each.value.enable_tfa
  enable_mfa = each.value.enable_mfa

  auth_grants_json = coalesce(
    each.value.auth_grants_json,
    jsonencode([
      for g in coalesce(each.value.auth_grants, []) : merge(
        {
          groupId   = try(tonumber(akamai_iam_group.group[g.group_key].id), g.group_id)
          isBlocked = g.is_blocked
        },
        g.role_key != null || g.role_id != null ? {
          roleId = try(tonumber(akamai_iam_role.role[g.role_key].id), g.role_id)
        } : {},
        length(coalesce(g.sub_grants, [])) > 0 ? {
          subGroups = [
            for s in g.sub_grants : merge(
              {
                groupId   = try(tonumber(akamai_iam_group.group[s.group_key].id), s.group_id)
                isBlocked = s.is_blocked
              },
              s.role_key != null || s.role_id != null ? {
                roleId = try(tonumber(akamai_iam_role.role[s.role_key].id), s.role_id)
              } : {}
            )
          ]
        } : {}
      )
    ])
  )

  contact_type       = each.value.contact_type
  job_title          = each.value.job_title
  time_zone          = each.value.time_zone
  secondary_email    = each.value.secondary_email
  mobile_phone       = each.value.mobile_phone
  address            = each.value.address
  city               = each.value.city
  state              = each.value.state
  zip_code           = each.value.zip_code
  preferred_language = each.value.preferred_language
  session_timeout    = each.value.session_timeout
  lock               = each.value.lock
  password           = each.value.password

  dynamic "user_notifications" {
    for_each = each.value.user_notifications == null ? [] : [each.value.user_notifications]
    content {
      enable_email_notifications                = user_notifications.value.enable_email_notifications
      password_expiry                           = user_notifications.value.password_expiry
      proactive                                 = user_notifications.value.proactive
      upgrade                                   = user_notifications.value.upgrade
      api_client_credential_expiry_notification = user_notifications.value.api_client_credential_expiry_notification
      new_user_notification                     = user_notifications.value.new_user_notification
    }
  }
}

resource "akamai_iam_api_client" "api_client" {
  for_each = var.api_clients

  client_name                = each.value.client_name
  client_type                = each.value.client_type
  authorized_users           = each.value.authorized_users
  client_description         = each.value.client_description
  allow_account_switch       = each.value.allow_account_switch
  can_auto_create_credential = each.value.can_auto_create_credential
  notification_emails        = each.value.notification_emails
  lock                       = each.value.lock

  group_access = merge(
    {
      clone_authorized_user_groups = each.value.group_access.clone_authorized_user_groups
    },
    length(each.value.group_access.groups) > 0 ? {
      groups = [
        for g in each.value.group_access.groups : merge(
          {
            group_id = try(tonumber(akamai_iam_group.group[g.group_key].id), g.group_id)
            role_id  = try(tonumber(akamai_iam_role.role[g.role_key].id), g.role_id)
          },
          length(coalesce(g.sub_groups, [])) > 0 ? {
            sub_groups = [
              for s in g.sub_groups : {
                group_id = try(tonumber(akamai_iam_group.group[s.group_key].id), s.group_id)
                role_id  = try(tonumber(akamai_iam_role.role[s.role_key].id), s.role_id)
              }
            ]
          } : {}
        )
      ]
    } : {}
  )

  api_access = merge(
    {
      all_accessible_apis = each.value.api_access.all_accessible_apis
    },
    length(each.value.api_access.apis) > 0 ? {
      apis = [
        for a in each.value.api_access.apis : {
          api_id       = a.api_id
          access_level = a.access_level
        }
      ]
    } : {}
  )

  purge_options = each.value.purge_options == null ? null : {
    can_purge_by_cache_tag = each.value.purge_options.can_purge_by_cache_tag
    can_purge_by_cp_code   = each.value.purge_options.can_purge_by_cp_code
    cp_code_access = {
      all_current_and_new_cp_codes = each.value.purge_options.cp_code_access.all_current_and_new_cp_codes
      cp_codes                     = each.value.purge_options.cp_code_access.cp_codes
    }
  }

  ip_acl = each.value.ip_acl == null ? null : {
    cidr   = each.value.ip_acl.cidr
    enable = each.value.ip_acl.enable
  }

  credential = {
    description = each.value.credential.description
    expires_on  = each.value.credential.expires_on
    status      = each.value.credential.status
  }
}

resource "akamai_iam_cidr_block" "cidr_block" {
  for_each = var.cidr_blocks

  cidr_block = each.value.cidr_block
  enabled    = each.value.enabled
  comments   = each.value.comments
}

resource "akamai_iam_ip_allowlist" "ip_allowlist" {
  count = var.ip_allowlist == null ? 0 : 1

  enable = var.ip_allowlist.enable
}

resource "akamai_iam_blocked_user_properties" "blocked" {
  for_each = var.blocked_user_properties

  identity_id        = try(akamai_iam_user.user[each.value.user_key].id, each.value.identity_id)
  group_id           = try(tonumber(akamai_iam_group.group[each.value.group_key].id), each.value.group_id)
  blocked_properties = each.value.property_ids
}
