variable "datasources" {
  description = "Map of NS1 data sources keyed by an arbitrary unique identifier. `config` shape depends on `sourcetype` (see the NS1 API `GET /v1/data/sourcetypes`)."
  type = map(object({
    name       = string
    sourcetype = string
    config     = optional(map(string), {})
  }))
}
