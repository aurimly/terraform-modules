mock_provider "akamai" {
  mock_resource "akamai_datastream" {
    defaults = {
      id             = "12345"
      stream_version = 1
      latest_version = 1
      papi_json      = "{\"datastreamId\":12345}"
    }
  }
}

run "wiring" {
  command = plan

  variables {
    streams = {
      "www-cdn" = {
        stream_name    = "example-www-cdn"
        contract_id    = "ctr_1-AB12"
        group_id       = "grp_12345"
        active         = true
        dataset_fields = [1, 2, 3]
        properties     = ["prp_12345"]
        delivery_configuration = {
          format          = "STRUCTURED"
          field_delimiter = "SPACE"
          frequency = {
            interval_in_secs = 60
          }
        }
        destination = {
          type         = "s3"
          display_name = "example-s3-logs"
          s3 = {
            access_key        = "ak"
            secret_access_key = "sk"
            bucket            = "example-logs"
            region            = "eu-central-1"
            path              = "cdn"
          }
        }
      }
    }
  }

  assert {
    condition     = length(output.stream_ids) == 1
    error_message = "the stream is created, keyed by map key"
  }

  assert {
    condition     = akamai_datastream.stream["www-cdn"].log_type == "CDN"
    error_message = "log_type defaults to CDN"
  }

  assert {
    condition     = akamai_datastream.stream["www-cdn"].active == true
    error_message = "active passes through"
  }

  assert {
    condition     = output.papi_json["www-cdn"] == "{\"datastreamId\":12345}"
    error_message = "papi_json output keyed by map key"
  }
}

run "rejects_bad_log_type" {
  command = plan

  variables {
    streams = {
      "bad" = {
        stream_name    = "bad-stream"
        log_type       = "SECURITY"
        properties     = ["prp_12345"]
        dataset_fields = [1]
        delivery_configuration = {
          format          = "STRUCTURED"
          field_delimiter = "SPACE"
          frequency = {
            interval_in_secs = 60
          }
        }
        destination = {
          type         = "s3"
          display_name = "bad"
          s3 = {
            access_key        = "ak"
            secret_access_key = "sk"
            bucket            = "bad"
            region            = "eu-central-1"
            path              = "bad"
          }
        }
      }
    }
  }

  expect_failures = [var.streams]
}

run "rejects_matrix_violation" {
  command = plan

  variables {
    streams = {
      "bad" = {
        stream_name     = "bad-stream"
        properties      = ["prp_12345"]
        app_sec_configs = [123]
        delivery_configuration = {
          format          = "STRUCTURED"
          field_delimiter = "SPACE"
          frequency = {
            interval_in_secs = 60
          }
        }
        destination = {
          type         = "s3"
          display_name = "bad"
          s3 = {
            access_key        = "ak"
            secret_access_key = "sk"
            bucket            = "bad"
            region            = "eu-central-1"
            path              = "bad"
          }
        }
      }
    }
  }

  expect_failures = [var.streams]
}

run "rejects_non_cdn_without_contract" {
  command = plan

  variables {
    streams = {
      "bad" = {
        stream_name     = "bad-stream"
        log_type        = "APPSEC"
        app_sec_configs = [123]
        delivery_configuration = {
          format          = "STRUCTURED"
          field_delimiter = "SPACE"
          frequency = {
            interval_in_secs = 60
          }
        }
        destination = {
          type         = "s3"
          display_name = "bad"
          s3 = {
            access_key        = "ak"
            secret_access_key = "sk"
            bucket            = "bad"
            region            = "eu-central-1"
            path              = "bad"
          }
        }
      }
    }
  }

  expect_failures = [var.streams]
}

run "rejects_structured_without_delimiter" {
  command = plan

  variables {
    streams = {
      "bad" = {
        stream_name    = "bad-stream"
        properties     = ["prp_12345"]
        dataset_fields = [1]
        delivery_configuration = {
          format = "STRUCTURED"
          frequency = {
            interval_in_secs = 60
          }
        }
        destination = {
          type         = "s3"
          display_name = "bad"
          s3 = {
            access_key        = "ak"
            secret_access_key = "sk"
            bucket            = "bad"
            region            = "eu-central-1"
            path              = "bad"
          }
        }
      }
    }
  }

  expect_failures = [var.streams]
}

run "rejects_json_with_delimiter" {
  command = plan

  variables {
    streams = {
      "bad" = {
        stream_name    = "bad-stream"
        properties     = ["prp_12345"]
        dataset_fields = [1]
        delivery_configuration = {
          format          = "JSON"
          field_delimiter = "SPACE"
          frequency = {
            interval_in_secs = 60
          }
        }
        destination = {
          type         = "s3"
          display_name = "bad"
          s3 = {
            access_key        = "ak"
            secret_access_key = "sk"
            bucket            = "bad"
            region            = "eu-central-1"
            path              = "bad"
          }
        }
      }
    }
  }

  expect_failures = [var.streams]
}

run "rejects_bad_interval" {
  command = plan

  variables {
    streams = {
      "bad" = {
        stream_name    = "bad-stream"
        properties     = ["prp_12345"]
        dataset_fields = [1]
        delivery_configuration = {
          format          = "STRUCTURED"
          field_delimiter = "SPACE"
          frequency = {
            interval_in_secs = 45
          }
        }
        destination = {
          type         = "s3"
          display_name = "bad"
          s3 = {
            access_key        = "ak"
            secret_access_key = "sk"
            bucket            = "bad"
            region            = "eu-central-1"
            path              = "bad"
          }
        }
      }
    }
  }

  expect_failures = [var.streams]
}

run "rejects_unknown_destination_type" {
  command = plan

  variables {
    streams = {
      "bad" = {
        stream_name    = "bad-stream"
        properties     = ["prp_12345"]
        dataset_fields = [1]
        delivery_configuration = {
          format          = "STRUCTURED"
          field_delimiter = "SPACE"
          frequency = {
            interval_in_secs = 60
          }
        }
        destination = {
          type         = "kafka"
          display_name = "bad"
        }
      }
    }
  }

  expect_failures = [var.streams]
}

run "rejects_connector_mismatch" {
  command = plan

  variables {
    streams = {
      "bad" = {
        stream_name    = "bad-stream"
        properties     = ["prp_12345"]
        dataset_fields = [1]
        delivery_configuration = {
          format          = "STRUCTURED"
          field_delimiter = "SPACE"
          frequency = {
            interval_in_secs = 60
          }
        }
        destination = {
          type         = "https"
          display_name = "bad"
          s3 = {
            access_key        = "ak"
            secret_access_key = "sk"
            bucket            = "bad"
            region            = "eu-central-1"
            path              = "bad"
          }
        }
      }
    }
  }

  expect_failures = [var.streams]
}

run "rejects_json_only_connector_with_structured" {
  command = plan

  variables {
    streams = {
      "bad" = {
        stream_name    = "bad-stream"
        properties     = ["prp_12345"]
        dataset_fields = [1]
        delivery_configuration = {
          format          = "STRUCTURED"
          field_delimiter = "SPACE"
          frequency = {
            interval_in_secs = 60
          }
        }
        destination = {
          type         = "elasticsearch"
          display_name = "bad"
          elasticsearch = {
            endpoint   = "https://es.example.example:9200"
            index_name = "cdn-logs"
            user_name  = "logwriter"
            password   = "<redacted>"
          }
        }
      }
    }
  }

  expect_failures = [var.streams]
}
