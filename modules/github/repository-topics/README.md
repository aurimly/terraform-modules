# github/repository-topics

Map-keyed module for GitHub repository topics (`github_repository_topics`).

One resource is created per repository. The map key is the repository name:
exactly one topics resource may exist per repository, so the map enforces
that identity instead of carrying a separate `repository` attribute.

## Auth

The provider reads `GITHUB_TOKEN` (a PAT with `repo` scope, or a fine-grained
PAT with repository contents/metadata write access) and `GITHUB_OWNER` from
the environment. No token is committed.

## Provider versions

- Module floor: `integrations/github >= 6.0.0`.
- `github_repository_topics` has existed since provider v5.35.0; nothing in
  this module needs a newer feature.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `repository_topics` | `map(object)` | — | Map of topics keyed by repository name. |

Plan-time validations: repository names match GitHub's name character set;
topics are lowercase letters, digits or hyphens, start with a letter or
digit, and are at most 50 characters; topics are unique and at most 20 per
repository.

### `repository_topics` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `topics` | `list(string)` | — | Topics to set on the repository. An empty list clears all topics. |

## Outputs

`topics` — map of repository name => sorted topic list;
`repository_names` — map of key => repository name.

## Import

- `github_repository_topics` ← `<repository>` (e.g. `example-repo`).

## Notes

- **Do not combine with `modules/github/repository` for the same repo.** That
  module always sets the repository's inline `topics` attribute (default
  `[]`), so both resources would fight over the topic list on every apply.
  Use this module for repositories managed outside that module, for example
  repositories read through a data source.
- The provider stores topics as a set; order is not significant and the
  output sorts them for stable comparisons.
- Destroying the resource removes all topics from the repository. It does not
  preserve the previous topic list, and it fails on an archived repository
  because archived repositories are read-only.

## Example

```hcl
repository_topics = {
  "example-repo" = {
    topics = ["infra", "terraform", "platform"]
  }
  "example-service" = {
    topics = ["service", "go"]
  }
}
```
