mock_provider "cloudflare" {
  mock_resource "cloudflare_workers_cron_trigger" {
    defaults = {
      id = "example-script"
    }
  }
}

run "wiring" {
  command = plan

  variables {
    account_id = "023e105f4ecef8ad9ca31a8372d0c353"

    cron_triggers = {
      "cleaner" = {
        script_name = "example-cleaner"
        schedules   = ["*/5 * * * *", "0 3 * * 1"]
      }
      "reporter" = {
        account_id  = "023e105f4ecef8ad9ca31a8372d0c354"
        script_name = "example-reporter"
        schedules   = ["0 12 * * *"]
      }
      "cleared" = {
        script_name = "example-cleared"
        schedules   = []
      }
    }
  }

  assert {
    condition     = length(output.trigger_ids) == 3
    error_message = "three cron triggers created, keyed by map key"
  }

  assert {
    condition     = output.trigger_ids["cleaner"] == "example-script"
    error_message = "trigger ID keyed by map key"
  }
}

run "rejects_blank_cron" {
  command = plan

  variables {
    account_id = "023e105f4ecef8ad9ca31a8372d0c353"

    cron_triggers = {
      "bad" = {
        script_name = "example-script"
        schedules   = ["*/5 * * * *", "  "]
      }
    }
  }

  expect_failures = [var.cron_triggers]
}

run "rejects_blank_script_name" {
  command = plan

  variables {
    account_id = "023e105f4ecef8ad9ca31a8372d0c353"

    cron_triggers = {
      "bad" = {
        script_name = ""
        schedules   = ["*/5 * * * *"]
      }
    }
  }

  expect_failures = [var.cron_triggers]
}

run "rejects_duplicate_script" {
  command = plan

  variables {
    account_id = "023e105f4ecef8ad9ca31a8372d0c353"

    cron_triggers = {
      "first" = {
        script_name = "example-script"
        schedules   = ["*/5 * * * *"]
      }
      "second" = {
        script_name = "example-script"
        schedules   = ["0 3 * * 1"]
      }
    }
  }

  expect_failures = [var.cron_triggers]
}

run "rejects_missing_account" {
  command = plan

  variables {
    cron_triggers = {
      "bad" = {
        script_name = "example-script"
        schedules   = ["*/5 * * * *"]
      }
    }
  }

  expect_failures = [resource.cloudflare_workers_cron_trigger.trigger["bad"]]
}
