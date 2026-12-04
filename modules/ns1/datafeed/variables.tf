variable "datafeeds" {
  description = "Map of NS1 data feeds keyed by an arbitrary unique identifier. `source_id` is a datasource ID (e.g. `dependency.datasource.outputs.datasource_ids[\"key\"]`), passed through by the consumer."
  type = map(object({
    source_id = string
    name      = string
    config    = optional(map(string), {})
  }))
}
