terraform {
  source = "../../"
}

# Example inputs (commented). To validate against Snowflake, replace the inputs
# below with real values (needs a Snowflake account; the provider config lives
# at the consumer unit level, e.g. SNOWFLAKE_* env vars or ~/.snowflake/config).
# snowflake_tag requires a warehouse (tag_references) via DEFAULT_WAREHOUSE or
# the provider warehouse setting. terragrunt validate with the placeholder
# inputs needs no Snowflake connection — nothing here calls the API.
#
# inputs = {
#   tags = {
#     "cost_center" = {
#       database               = "DB_ANALYTICS"
#       schema                 = "GOVERNANCE"
#       name                   = "TAG_COST_CENTER"
#       ordered_allowed_values = ["finance", "engineering", ""]
#       propagate              = "ON_DEPENDENCY"
#     }
#   }
#   tag_associations = {
#     "orders" = {
#       tag_key            = "cost_center"
#       object_type        = "TABLE"
#       object_identifiers = ["\"DB_ANALYTICS\".\"RAW\".\"ORDERS\""]
#       tag_value          = "finance"
#     }
#   }
# }

inputs = {
  tags = {
    "example" = {
      database               = "DB_EXAMPLE"
      schema                 = "GOVERNANCE"
      name                   = "TAG_EXAMPLE_COST_CENTER"
      ordered_allowed_values = ["finance", "engineering", ""]
      propagate              = "ON_DEPENDENCY"
    }
  }
  tag_associations = {
    "example_table" = {
      tag_key            = "example"
      object_type        = "TABLE"
      object_identifiers = ["\"DB_EXAMPLE\".\"RAW\".\"TABLE_EXAMPLE\""]
      tag_value          = "finance"
    }
  }
}
