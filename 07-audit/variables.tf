variable "aws_region" {
  description = "Home region of the trail"
  type        = string
  default     = "eu-west-1"
}

variable "aws_profile" {
  description = "Management account profile, null in CI"
  type        = string
  default     = null
}

variable "assume_role_arn" {
  description = "Governance role in the management account, set by the pipeline"
  type        = string
  default     = null
}

variable "organization_name" {
  type = string
}

variable "log_archive_account" {
  description = "Account that keeps the trail, created in the bootstrap"
  type        = string
  default     = "log-archive"
}

variable "tags" {
  type    = map(string)
  default = {}
}
