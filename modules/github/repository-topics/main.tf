terraform {
  required_providers {
    github = {
      source  = "integrations/github"
      version = ">= 6.0.0"
    }
  }
}

resource "github_repository_topics" "topics" {
  for_each = var.repository_topics

  repository = each.key
  topics     = each.value.topics
}
