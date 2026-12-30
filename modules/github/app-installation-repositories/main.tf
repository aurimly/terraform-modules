terraform {
  required_providers {
    github = {
      source  = "integrations/github"
      version = ">= 6.0.0"
    }
  }
}

locals {
  selected_repository_names = toset(flatten([
    for entry in values(var.installations) : entry.selected_repositories
  ]))
}

data "github_repository" "selected" {
  for_each = local.selected_repository_names

  name = each.value
}

locals {
  canonical_repository_names = {
    for name, repository in data.github_repository.selected : name => split("/", repository.full_name)[1]
  }
}

resource "github_app_installation_repositories" "installation" {
  for_each = var.installations

  installation_id = each.value.installation_id
  selected_repositories = toset([
    for repository in each.value.selected_repositories : local.canonical_repository_names[repository]
  ])

  lifecycle {
    precondition {
      condition = alltrue([
        for repository in each.value.selected_repositories :
        lower(local.canonical_repository_names[repository]) == lower(repository)
      ])
      error_message = "Each selected repository lookup must resolve to the same name case-insensitively under the configured GITHUB_OWNER. Repository renames and redirects are not accepted; use the current canonical repository name."
    }
  }
}
