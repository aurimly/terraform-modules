variable "vpc_links" {
  description = "Map of API Gateway VPC links keyed by an arbitrary identifier. Each entry creates one REST API (v1) or HTTP API (v2) VPC link, selected by type."
  type = map(object({
    name               = string
    type               = string
    description        = optional(string)
    target_arns        = optional(list(string), [])
    subnet_ids         = optional(list(string), [])
    security_group_ids = optional(list(string), [])
    tags               = optional(map(string), {})
  }))
  default = {}

  validation {
    condition     = alltrue([for l in var.vpc_links : contains(["REST", "HTTP"], l.type)])
    error_message = "type must be REST (API Gateway v1) or HTTP (API Gateway v2), case-sensitive."
  }

  validation {
    condition     = alltrue([for l in var.vpc_links : length(trimspace(l.name)) > 0])
    error_message = "name must not be blank."
  }

  validation {
    condition     = alltrue([for l in var.vpc_links : l.type != "HTTP" || length(l.name) <= 128])
    error_message = "HTTP VPC link names must be at most 128 characters (API Gateway v2 limit)."
  }

  validation {
    condition     = alltrue([for l in var.vpc_links : l.type != "REST" || length(l.target_arns) == 1])
    error_message = "REST VPC links require exactly one target_arns entry (a network load balancer ARN; AWS currently supports one target)."
  }

  validation {
    condition     = alltrue([for l in var.vpc_links : l.type != "REST" || alltrue([for a in l.target_arns : length(trimspace(a)) > 0])])
    error_message = "REST VPC link target_arns entries must not be blank."
  }

  validation {
    condition     = alltrue([for l in var.vpc_links : l.type != "REST" || (length(l.subnet_ids) == 0 && length(l.security_group_ids) == 0)])
    error_message = "subnet_ids and security_group_ids belong to HTTP VPC links; REST links target network load balancers instead."
  }

  validation {
    condition     = alltrue([for l in var.vpc_links : l.type != "HTTP" || length(l.subnet_ids) > 0])
    error_message = "HTTP VPC links require at least one subnet_id."
  }

  validation {
    condition     = alltrue([for l in var.vpc_links : l.type != "HTTP" || length(l.security_group_ids) > 0])
    error_message = "HTTP VPC links require at least one security_group_id."
  }

  validation {
    condition     = alltrue([for l in var.vpc_links : l.type != "HTTP" || (length(l.target_arns) == 0 && l.description == null)])
    error_message = "target_arns and description belong to REST VPC links; HTTP links are defined by subnets and security groups."
  }
}

locals {
  rest_links = { for k, l in var.vpc_links : k => l if l.type == "REST" }
  http_links = { for k, l in var.vpc_links : k => l if l.type == "HTTP" }
}
