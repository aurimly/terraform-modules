variable "cp_codes" {
  description = "Map of CP codes keyed by an arbitrary unique identifier. CP codes cannot be deleted — destroy only drops the state entry. Creation reuses an existing CP code with the same name under the contract and group (which may carry a different product than the configured product_id). contract_id, group_id and product_id are immutable after creation; name is updatable."
  type = map(object({
    name        = string
    contract_id = string
    group_id    = string
    product_id  = string
  }))

  validation {
    condition     = alltrue([for c in var.cp_codes : length(trimspace(c.name)) > 0])
    error_message = "name must not be empty or whitespace."
  }
}
