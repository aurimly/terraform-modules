# databricks/job

Map-keyed module for module-created Databricks jobs (`databricks_job`). Each
entry in `jobs` creates one whole job with existing-cluster notebook or Python
tasks, optional schedule and run_as, tags, concurrency and timeout settings.

Requires the `databricks` provider (`databricks/databricks`) version 1.48.0 or
newer. Uses a **workspace-level provider**; configure it at the consumer unit.

## Whole-job contract

- This module **owns the complete job definition**. Task-job creates use the
  Go SDK path and updates use `Jobs.Reset`, which overwrites all job settings;
  omitted queueing is disabled on create and reset by the provider. Anything
  not represented in the module input is reset or omitted on update. Use it
  only for jobs created and managed by this module.
- **Do not import or adopt existing jobs.** An imported job with libraries,
  retries, notifications, other task types or other settings cannot be
  described here and will lose those settings on the next update. The numeric
  job ID output is for identification only; no import address is supported.
- Supported tasks are limited to `notebook_task` and `spark_python_task` on an
  `existing_cluster_id`; paths must be absolute workspace paths starting with
  `/`. There is no implicit serverless compute, job cluster or new cluster.
- Explicitly unexposed: legacy single-task root task/format, Git source, all
  other task types (SQL, run-job, pipeline, wheel/JAR, etc.), job/new clusters,
  environments, libraries, retries, email/webhook/notification settings,
  triggers/continuous, `run_as.group_name`, `schedule.sql_condition`, task
  disabled/environment_variables_key/source/warehouse_id, `depends_on.outcome`,
  job-level `parameter` (task-level `base_parameters` and `parameters` are
  supported), queueing, health, timeouts, `control_run_state`, `edit_mode`,
  budget/usage policies and `performance_target`.
- Task map keys become `task_key` values and dependencies use those keys;
  task keys and dependencies are emitted in sorted order to avoid spurious
  reorder diffs. Python `parameters` argument order is preserved. Reordering
  tasks or dependencies can still produce plan diffs; keep map keys stable.
- Deleting a job entry deletes the job. Interactive compute attached to
  existing clusters is billed separately; task runs can consume cluster
  resources and the configured execution identity's permissions (the job owner
  by default).

## Limits and operational notes

- **1–100 tasks per job** (module policy, conservative across provider
  versions; the latest SDK paginates job reads while older versions read a
  single page). **Up to 25 tags per job**; tag keys must be non-blank and tag
  values non-null strings. Cloud-specific tag limits are left to the API; an
  empty `tags` map may be omitted on the wire.
- `max_concurrent_runs` must be an integer 1–1000 when set. `0` is rejected:
  the provider reads it through `GetOk`/`omitempty`, so a planned zero can be
  omitted on the wire and an unpaused job can start runs. Omit it for the
  provider default of 1; never rely on zero as a stop. A paused schedule does
  not prevent manual runs.
- `timeout_seconds` must be a non-negative whole integer when set; `0` and
  omission both mean no timeout.
- `schedule.pause_status` defaults to `PAUSED` in this module (deliberately
  different from the provider's `UNPAUSED` default) and accepts `PAUSED` or
  `UNPAUSED` case-insensitively, normalized to uppercase.
- `run_as` accepts exactly one of `user_name` or `service_principal_name`
  (application ID UUID, not SCIM ID or display name). Omitted `run_as` defaults
  to the job creator on creation and is computed on read. A `run_as` user must
  be active and normally be the caller for non-admin callers. A `run_as`
  service principal must be active, and the caller configuring `run_as` must
  hold the Service Principal User (`servicePrincipal/user`) role on that
  selected active principal (the role is granted to the caller on the service
  principal, not to the service principal itself). Runs execute with the
  configured execution identity's permissions, not the caller's. Check
  execution privileges before setting it.
- Do not put credentials or secrets in tags or task parameters; they are
  stored in job configuration.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `jobs` | `map(object)` | `{}` | Jobs keyed by an arbitrary stable ID. |

Plan-time validation: map keys are non-empty; each job has a non-empty `name`,
at most 25 tags with non-blank keys and non-null values, `max_concurrent_runs`
in 1–1000 (whole), `timeout_seconds` a non-negative whole integer; schedule
cron/timezone are non-blank and pause status is `PAUSED`/`UNPAUSED`; `run_as`
sets exactly one non-blank selector; 1–100 tasks with non-empty keys; each task
has a non-empty `existing_cluster_id` and exactly one task block; paths are
non-blank and start with `/`; `depends_on` entries are non-blank existing keys
and never self-references; task map keys and base-parameter keys are non-blank
and parameter values/elements are non-null.

### `jobs` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | — | Job name (required by the module; provider treats it as optional). |
| `description` | `string` | `null` | Optional description. |
| `tags` | `map(string)` | `null` | Up to 25 job tags. |
| `max_concurrent_runs` | `number` | `null` | Whole integer 1–1000; omit for provider default 1. |
| `timeout_seconds` | `number` | `null` | Non-negative whole integer; 0 or omit for no timeout. |
| `schedule` | `object` | `null` | Optional schedule: `quartz_cron_expression`, `timezone_id`, `pause_status` (default `PAUSED`). |
| `run_as` | `object` | `null` | Optional `{ user_name, service_principal_name }` — exactly one selector. |
| `tasks` | `map(object)` | — | 1–100 tasks keyed by task key. |

### `tasks` object

| Attribute | Type | Default | Description |
|---|---|---|---|
| `existing_cluster_id` | `string` | — | Existing cluster ID. |
| `depends_on` | `set(string)` | `[]` | Task keys this task depends on. |
| `notebook_task` | `object` | `null` | `{ notebook_path, base_parameters }`; `notebook_path` absolute workspace path. Mutually exclusive with `spark_python_task`. |
| `spark_python_task` | `object` | `null` | `{ python_file, parameters }`; `python_file` absolute workspace path. Parameters preserve list order. Mutually exclusive with `notebook_task`. |

## Outputs

| Name | Description |
|---|---|
| `job_ids` | Map of job key => numeric job ID (string form). |
| `job_urls` | Map of job key => provider-generated job URL. |

## Example

```hcl
jobs = {
  "nightly-etl" = {
    name = "Example Nightly ETL"
    tags = {
      workload = "example"
    }
    max_concurrent_runs = 1
    timeout_seconds     = 3600
    schedule = {
      quartz_cron_expression = "0 0 2 * * ?"
      timezone_id            = "UTC"
      pause_status           = "PAUSED"
    }
    tasks = {
      "prepare" = {
        existing_cluster_id = "0123-456789-abcdef"
        spark_python_task = {
          python_file = "/Repos/example/etl/prepare.py"
          parameters  = ["--date", "yesterday"]
        }
      }
      "publish" = {
        existing_cluster_id = "0123-456789-abcdef"
        depends_on          = ["prepare"]
        notebook_task = {
          notebook_path   = "/Repos/example/etl/publish"
          base_parameters = { env = "example" }
        }
      }
    }
  }
}
```

## Import

Not supported. Do not import existing jobs; see the whole-job contract above.
