terraform {
  required_providers {
    databricks = {
      source  = "databricks/databricks"
      version = ">= 1.48.0"
    }
  }
}

locals {
  jobs = {
    for key, job in(var.jobs == null ? {} : var.jobs) : key => {
      name                = job.name
      description         = job.description
      tags                = job.tags
      max_concurrent_runs = job.max_concurrent_runs
      timeout_seconds     = job.timeout_seconds
      schedule = job.schedule == null ? null : {
        quartz_cron_expression = job.schedule.quartz_cron_expression
        timezone_id            = job.schedule.timezone_id
        pause_status           = upper(job.schedule.pause_status == null ? "PAUSED" : job.schedule.pause_status)
      }
      run_as = job.run_as
      tasks = job.tasks == null ? {} : {
        for task_key, task in job.tasks : task_key => task if task != null
      }
    } if job != null
  }
}

resource "databricks_job" "this" {
  for_each = local.jobs

  name                = each.value.name
  description         = each.value.description
  tags                = each.value.tags
  max_concurrent_runs = each.value.max_concurrent_runs
  timeout_seconds     = each.value.timeout_seconds

  dynamic "schedule" {
    for_each = each.value.schedule == null ? [] : [each.value.schedule]

    content {
      quartz_cron_expression = schedule.value.quartz_cron_expression
      timezone_id            = schedule.value.timezone_id
      pause_status           = schedule.value.pause_status
    }
  }

  dynamic "run_as" {
    for_each = each.value.run_as == null ? [] : [each.value.run_as]

    content {
      user_name              = run_as.value.user_name
      service_principal_name = run_as.value.service_principal_name
    }
  }

  dynamic "task" {
    for_each = [for task_key in sort(keys(each.value.tasks)) : {
      key  = task_key
      task = each.value.tasks[task_key]
    }]

    content {
      task_key            = task.value.key
      existing_cluster_id = task.value.task.existing_cluster_id

      dynamic "depends_on" {
        for_each = [for dep in sort([
          for d in(task.value.task.depends_on == null ? [] : task.value.task.depends_on) : d if d != null
        ]) : { task_key = dep }]

        content {
          task_key = depends_on.value.task_key
        }
      }

      dynamic "notebook_task" {
        for_each = task.value.task.notebook_task == null ? [] : [task.value.task.notebook_task]

        content {
          notebook_path   = notebook_task.value.notebook_path
          base_parameters = notebook_task.value.base_parameters
        }
      }

      dynamic "spark_python_task" {
        for_each = task.value.task.spark_python_task == null ? [] : [task.value.task.spark_python_task]

        content {
          python_file = spark_python_task.value.python_file
          parameters  = spark_python_task.value.parameters
        }
      }
    }
  }
}
