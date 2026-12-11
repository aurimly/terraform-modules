terraform {
  source = "../../"
}

# Example inputs (commented). To validate against AWS, replace the inputs below
# with real values (needs AWS creds). terragrunt validate with empty maps
# needs no creds.
#
# inputs = {
#   databases = {
#     "raw" = {
#       name        = "example_raw"
#       description = "Raw event data"
#     }
#   }
#   tables = {
#     "events" = {
#       name         = "events"
#       database_key = "raw"
#       storage_descriptor = {
#         location      = "s3://example-bucket/events/"
#         input_format  = "org.apache.hadoop.mapred.TextInputFormat"
#         output_format = "org.apache.hadoop.hive.ql.io.HiveIgnoreKeyTextOutputFormat"
#         columns = [
#           { name = "id", type = "string" },
#           { name = "ts", type = "timestamp" },
#         ]
#       }
#     }
#   }
#   crawlers = {
#     "raw-s3" = {
#       name         = "example-raw-s3"
#       role         = "arn:aws:iam::123456789012:role/example-glue"
#       database_key = "raw"
#       s3_targets = [
#         { path = "s3://example-bucket/events/" },
#       ]
#     }
#   }
#   jobs = {
#     "transform" = {
#       name     = "example-transform"
#       role_arn = "arn:aws:iam::123456789012:role/example-glue"
#       command = {
#         script_location = "s3://example-bucket/scripts/transform.py"
#         name            = "glueetl"
#         python_version  = "3"
#       }
#       glue_version      = "5.0"
#       worker_type       = "G.1X"
#       number_of_workers = 2
#     }
#   }
# }

inputs = {
  databases = {}
  tables    = {}
  crawlers  = {}
  jobs      = {}
}
