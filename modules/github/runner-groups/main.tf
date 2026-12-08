terraform {
  required_version = ">= 1.9.0"

  required_providers {
    github = {
      source  = "integrations/github"
      version = ">= 6.9.0"
    }
  }
}

resource "github_actions_runner_group" "group" {
  for_each = var.runner_groups

  name                       = each.value.name
  visibility                 = each.value.visibility
  allows_public_repositories = each.value.allows_public_repositories
  restricted_to_workflows    = each.value.restricted_to_workflows
  selected_workflows         = each.value.selected_workflows
  selected_repository_ids    = each.value.selected_repository_ids
}

resource "github_actions_hosted_runner" "runner" {
  for_each = var.hosted_runners

  name              = each.value.name
  size              = each.value.size
  runner_group_id   = each.value.runner_group_key != null ? tonumber(github_actions_runner_group.group[each.value.runner_group_key].id) : each.value.runner_group_id
  maximum_runners   = each.value.maximum_runners
  public_ip_enabled = each.value.public_ip_enabled
  image_version     = each.value.image_version

  image {
    id     = each.value.image.id
    source = each.value.image.source
  }

  dynamic "timeouts" {
    for_each = each.value.timeouts != null ? [each.value.timeouts] : []

    content {
      delete = timeouts.value.delete
    }
  }
}
