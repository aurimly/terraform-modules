terraform {
  required_providers {
    github = {
      source  = "integrations/github"
      version = ">= 6.0.0"
    }
  }
}

resource "github_codespaces_secret" "repository_secret" {
  for_each = var.repository_secrets

  repository      = each.value.repository
  secret_name     = each.value.secret_name
  plaintext_value = each.value.value
  encrypted_value = each.value.value_encrypted
}

resource "github_codespaces_organization_secret" "organization_secret" {
  for_each = var.organization_secrets

  secret_name             = each.key
  plaintext_value         = each.value.value
  encrypted_value         = each.value.value_encrypted
  visibility              = each.value.visibility
  selected_repository_ids = each.value.selected_repository_ids
}
