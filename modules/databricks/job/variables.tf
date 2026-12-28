variable "jobs" {
  description = "Map of module-created Databricks jobs (databricks_job) keyed by an arbitrary stable identifier. Supports existing-cluster notebook and Python tasks only; the module owns the whole job definition and does not support importing or adopting existing jobs."
  type = map(object({
    name                = string
    description         = optional(string)
    tags                = optional(map(string))
    max_concurrent_runs = optional(number)
    timeout_seconds     = optional(number)
    schedule = optional(object({
      quartz_cron_expression = string
      timezone_id            = string
      pause_status           = optional(string, "PAUSED")
    }))
    run_as = optional(object({
      user_name              = optional(string)
      service_principal_name = optional(string)
    }))
    tasks = map(object({
      existing_cluster_id = string
      depends_on          = optional(set(string), [])
      notebook_task = optional(object({
        notebook_path   = string
        base_parameters = optional(map(string))
      }))
      spark_python_task = optional(object({
        python_file = string
        parameters  = optional(list(string))
      }))
    }))
  }))
  default = {}

  validation {
    condition     = var.jobs == null ? false : alltrue([for k in keys(var.jobs) : length(trimspace(k)) > 0])
    error_message = "Job map keys must be non-empty strings."
  }

  validation {
    condition = var.jobs == null ? false : alltrue([
      for j in values(var.jobs) :
      j == null ? false : (
        j.name == null ? false : length(trimspace(j.name)) > 0
      )
    ])
    error_message = "Each job must set a non-empty name."
  }

  validation {
    condition = var.jobs == null ? false : alltrue([
      for j in values(var.jobs) :
      j == null ? false : (
        j.tags == null ? true : (
          length(j.tags) <= 25 &&
          alltrue([
            for k, v in j.tags :
            length(trimspace(k)) > 0 && !(v == null)
          ])
        )
      )
    ])
    error_message = "Each job may set at most 25 tags; tag keys must be non-blank and tag values must be non-null strings."
  }

  validation {
    condition = var.jobs == null ? false : alltrue([
      for j in values(var.jobs) :
      j == null ? false : (
        j.max_concurrent_runs == null ? true : (
          j.max_concurrent_runs >= 1 &&
          j.max_concurrent_runs <= 1000 &&
          floor(j.max_concurrent_runs) == j.max_concurrent_runs
        )
      )
    ])
    error_message = "max_concurrent_runs must be a whole integer between 1 and 1000 when set; 0 is rejected because the provider can omit it on the wire."
  }

  validation {
    condition = var.jobs == null ? false : alltrue([
      for j in values(var.jobs) :
      j == null ? false : (
        j.timeout_seconds == null ? true : (
          j.timeout_seconds >= 0 &&
          floor(j.timeout_seconds) == j.timeout_seconds
        )
      )
    ])
    error_message = "timeout_seconds must be a non-negative whole integer when set."
  }

  validation {
    condition = var.jobs == null ? false : alltrue([
      for j in values(var.jobs) :
      j == null ? false : (
        j.schedule == null ? true : (
          j.schedule.quartz_cron_expression == null ? false : (
            length(trimspace(j.schedule.quartz_cron_expression)) > 0 &&
            (j.schedule.timezone_id == null ? false : length(trimspace(j.schedule.timezone_id)) > 0) &&
            (j.schedule.pause_status == null ? false : contains(["PAUSED", "UNPAUSED"], upper(j.schedule.pause_status)))
          )
        )
      )
    ])
    error_message = "schedule requires a non-blank quartz_cron_expression and timezone_id, and pause_status must be PAUSED or UNPAUSED (case-insensitive)."
  }

  validation {
    condition = var.jobs == null ? false : alltrue([
      for j in values(var.jobs) :
      j == null ? false : (
        j.run_as == null ? true : (
          ((j.run_as.user_name != null) != (j.run_as.service_principal_name != null)) &&
          (j.run_as.user_name == null ? true : length(trimspace(j.run_as.user_name)) > 0) &&
          (j.run_as.service_principal_name == null ? true : length(trimspace(j.run_as.service_principal_name)) > 0)
        )
      )
    ])
    error_message = "run_as must set exactly one non-blank selector: user_name or service_principal_name."
  }

  validation {
    condition = var.jobs == null ? false : alltrue([
      for j in values(var.jobs) :
      j == null ? false : (
        j.tasks == null ? false : (
          length(j.tasks) >= 1 &&
          length(j.tasks) <= 100 &&
          alltrue([for tk in keys(j.tasks) : length(trimspace(tk)) > 0])
        )
      )
    ])
    error_message = "Each job must define between 1 and 100 tasks with non-empty task map keys."
  }

  validation {
    condition = var.jobs == null ? false : alltrue([
      for j in values(var.jobs) :
      j == null ? false : (
        j.tasks == null ? false : alltrue([
          for t in values(j.tasks) :
          t == null ? false : (
            t.existing_cluster_id == null ? false : (
              length(trimspace(t.existing_cluster_id)) > 0 && (
                (t.notebook_task != null && t.spark_python_task == null) ||
                (t.notebook_task == null && t.spark_python_task != null)
                ) && (
                t.notebook_task == null ? true : (
                  t.notebook_task.notebook_path == null ? false : (
                    length(trimspace(t.notebook_task.notebook_path)) > 0 &&
                    startswith(t.notebook_task.notebook_path, "/") &&
                    (t.notebook_task.base_parameters == null ? true : (
                      alltrue([
                        for bk, bv in t.notebook_task.base_parameters :
                        length(trimspace(bk)) > 0 && !(bv == null)
                      ])
                    ))
                  )
                )
                ) && (
                t.spark_python_task == null ? true : (
                  t.spark_python_task.python_file == null ? false : (
                    length(trimspace(t.spark_python_task.python_file)) > 0 &&
                    startswith(t.spark_python_task.python_file, "/") &&
                    (t.spark_python_task.parameters == null ? true : alltrue([
                      for p in t.spark_python_task.parameters : !(p == null)
                    ]))
                  )
                )
              )
            )
          )
        ])
      )
    ])
    error_message = "Each task needs a non-empty existing_cluster_id and exactly one of notebook_task or spark_python_task; paths must be non-blank absolute workspace paths (starting with '/'), parameter map keys must be non-blank, and parameter values/elements must be non-null."
  }

  validation {
    condition = var.jobs == null ? false : alltrue([
      for j in values(var.jobs) :
      j == null ? false : (
        j.tasks == null ? false : alltrue([
          for tk, t in j.tasks :
          t == null ? false : (
            t.depends_on == null ? true : alltrue([
              for d in t.depends_on :
              d == null ? false : (
                length(trimspace(d)) > 0 &&
                d != tk &&
                contains(keys(j.tasks), d)
              )
            ])
          )
        ])
      )
    ])
    error_message = "Task depends_on entries must be non-blank existing task map keys and must not reference the task itself."
  }
}
