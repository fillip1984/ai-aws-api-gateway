variable "project_name" {
  type        = string
  description = "Prefix used for AWS resource names"
  default     = "hello-api"

  validation {
    condition     = trimspace(var.project_name) != ""
    error_message = "project_name must not be empty."
  }
}

variable "aws_region" {
  type        = string
  description = "AWS region to deploy to"
  default     = "us-east-1"
}

variable "workload_name" {
  type        = string
  description = "Shared workload tag value applied to all taggable resources"
  default     = "api-gateway-lambda-workload"

  validation {
    condition     = trimspace(var.workload_name) != ""
    error_message = "workload_name must not be empty."
  }
}

variable "additional_tags" {
  type        = map(string)
  description = "Additional custom tags to merge into common resource tags"
  default     = {}
}
