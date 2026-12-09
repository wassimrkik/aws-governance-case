variable "aws_region" {
  type    = string
  default = "eu-west-1"
}

variable "aws_profile" {
  description = "Local profile, null in CI"
  type        = string
  default     = null
}

variable "deployment_role_arn" {
  description = "Role in the deployment account for local runs, null in CI"
  type        = string
  default     = null
}

variable "organization_name" {
  type = string
}

variable "target_ous" {
  description = "OU paths that get the baseline"
  type        = list(string)
}

variable "log_archive" {
  description = "Account that keeps the AWS Config recordings, created in the bootstrap, and its OU path"
  type        = object({ account = string, ou = string })
  default     = { account = "log-archive", ou = "Security" }
}

variable "alert_email" {
  description = "Receives the non-compliant AWS Config results, empty for none"
  type        = string
  default     = ""
}

variable "config_aggregator" {
  description = "One view of the Config results, after Config is delegated to the log archive account"
  type        = bool
  default     = false
}

variable "tags" {
  type    = map(string)
  default = {}
}
