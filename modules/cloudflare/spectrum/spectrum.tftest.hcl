mock_provider "cloudflare" {
  mock_resource "cloudflare_spectrum_application" {
    defaults = {
      id          = "e6ec9c4045884bf0b1f2f8e1bfa4d3a9"
      created_on  = "2026-01-01T00:00:00Z"
      modified_on = "2026-01-01T00:00:00Z"
    }
  }
}

run "wiring" {
  command = plan

  variables {
    zone_id = "023e105f4ecef8ad9ca31a8372d0c353"

    applications = {
      "ssh" = {
        protocol = "tcp/22"
        dns = {
          name = "ssh.example.example"
          type = "CNAME"
        }
        origin_direct = ["tcp://203.0.113.1:22"]
      }
      "worker-app" = {
        protocol = "tcp/3306"
        dns = {
          name = "db.example.example"
          type = "CNAME"
        }
        origin_worker_id = "e6ec9c4045884bf0b1f2f8e1bfa4d3a9"
        traffic_type     = "worker"
        tls              = "flexible"
      }
      "edge-app" = {
        protocol = "tcp/22"
        dns = {
          name = "edge.example.example"
          type = "ADDRESS"
        }
        origin_direct = ["tcp://203.0.113.4:22"]
        edge_ips = {
          type = "static"
          ips  = ["203.0.113.240"]
        }
      }
    }
  }

  assert {
    condition     = length(output.application_ids) == 3
    error_message = "three applications created, keyed by map key"
  }

  assert {
    condition     = output.application_dns_names["ssh"] == "ssh.example.example"
    error_message = "dns name output keyed by map key"
  }

  assert {
    condition     = cloudflare_spectrum_application.applications["worker-app"].origin_worker_id == "e6ec9c4045884bf0b1f2f8e1bfa4d3a9"
    error_message = "worker origin passes through"
  }
}

run "origin_wiring" {
  command = plan

  variables {
    zone_id = "023e105f4ecef8ad9ca31a8372d0c353"

    applications = {
      "web" = {
        protocol = "tcp/1000-2000"
        dns = {
          name = "web.example.example"
          type = "CNAME"
        }
        origin_dns = {
          name = "origin.example.example"
          ttl  = 600
        }
        origin_port = "8080-8090"
        edge_ips = {
          type         = "dynamic"
          connectivity = "all"
        }
      }
      "num-port" = {
        protocol = "tcp/3306"
        dns = {
          name = "db.example.example"
          type = "CNAME"
        }
        origin_direct = ["tcp://203.0.113.2:3306"]
        origin_port   = 3306
      }
    }
  }

  assert {
    condition     = length(output.application_ids) == 2
    error_message = "two applications created, keyed by map key"
  }

  assert {
    condition     = output.application_ids["web"] == "e6ec9c4045884bf0b1f2f8e1bfa4d3a9"
    error_message = "application ID keyed by map key"
  }
}

run "rejects_no_origin" {
  command = plan

  variables {
    zone_id = "023e105f4ecef8ad9ca31a8372d0c353"

    applications = {
      "no-origin" = {
        protocol = "tcp/22"
        dns = {
          name = "ssh.example.example"
          type = "CNAME"
        }
      }
    }
  }

  expect_failures = [resource.cloudflare_spectrum_application.applications["no-origin"]]
}

run "rejects_worker_with_direct" {
  command = plan

  variables {
    zone_id = "023e105f4ecef8ad9ca31a8372d0c353"

    applications = {
      "worker-direct" = {
        protocol = "tcp/3306"
        dns = {
          name = "db.example.example"
          type = "CNAME"
        }
        origin_worker_id = "e6ec9c4045884bf0b1f2f8e1bfa4d3a9"
        origin_direct    = ["tcp://203.0.113.1:3306"]
      }
    }
  }

  expect_failures = [resource.cloudflare_spectrum_application.applications["worker-direct"]]
}

run "rejects_blank_dns_name" {
  command = plan

  variables {
    zone_id = "023e105f4ecef8ad9ca31a8372d0c353"

    applications = {
      "blank" = {
        protocol = "tcp/22"
        dns = {
          name = "  "
          type = "CNAME"
        }
        origin_direct = ["tcp://203.0.113.1:22"]
      }
    }
  }

  expect_failures = [var.applications]
}

run "rejects_static_edge_without_ips" {
  command = plan

  variables {
    zone_id = "023e105f4ecef8ad9ca31a8372d0c353"

    applications = {
      "static-edge" = {
        protocol = "tcp/22"
        dns = {
          name = "ssh.example.example"
          type = "ADDRESS"
        }
        origin_direct = ["tcp://203.0.113.1:22"]
        edge_ips = {
          type = "static"
        }
      }
    }
  }

  expect_failures = [var.applications]
}

run "rejects_bad_origin_port" {
  command = plan

  variables {
    zone_id = "023e105f4ecef8ad9ca31a8372d0c353"

    applications = {
      "bad-port" = {
        protocol = "tcp/22"
        dns = {
          name = "ssh.example.example"
          type = "CNAME"
        }
        origin_direct = ["tcp://203.0.113.1:22"]
        origin_port   = "not-a-port"
      }
    }
  }

  expect_failures = [resource.cloudflare_spectrum_application.applications["bad-port"]]
}

run "rejects_missing_zone" {
  command = plan

  variables {
    applications = {
      "ssh" = {
        zone_id  = ""
        protocol = "tcp/22"
        dns = {
          name = "ssh.example.example"
          type = "CNAME"
        }
        origin_direct = ["tcp://203.0.113.1:22"]
      }
    }
  }

  expect_failures = [resource.cloudflare_spectrum_application.applications["ssh"]]
}
