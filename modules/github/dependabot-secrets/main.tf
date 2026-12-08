terraform {
  required_providers {
    github = {
      source  = "integrations/github"
      version = ">= 6.12.0"
    }
  }
}

resource "github_dependabot_secret" "repository_secret" {
  for_each = var.repository_secrets

  repository      = each.value.repository
  secret_name     = each.value.secret_name
  value           = each.value.value
  value_encrypted = each.value.value_encrypted
  key_id          = each.value.key_id
}

resource "github_dependabot_organization_secret" "organization_secret" {
  for_each = var.organization_secrets

  secret_name     = each.key
  value           = each.value.value
  value_encrypted = each.value.value_encrypted
  key_id          = each.value.key_id
  visibility      = each.value.visibility
}

resource "github_dependabot_organization_secret_repositories" "organization_secret_repositories" {
  for_each = {
    for key, secret in var.organization_secrets : key => secret if secret.selected_repository_ids != null
  }

  secret_name             = github_dependabot_organization_secret.organization_secret[each.key].secret_name
  selected_repository_ids = each.value.selected_repository_ids
}
