terraform {
  required_providers {
    github = {
      source  = "integrations/github"
      version = ">= 6.13.0"
    }
  }
}

resource "github_branch_default" "default_branch" {
  for_each = var.default_branches

  repository      = each.key
  branch          = each.value.branch
  rename          = each.value.rename
  wait_for_rename = each.value.wait_for_rename
}
