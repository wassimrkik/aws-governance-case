variable "aws_region" {
  description = "Region of the state bucket"
  type        = string
  default     = "eu-west-1"
}

variable "aws_profile" {
  type    = string
  default = null
}

variable "assume_role_arn" {
  description = "Read only role in the management account, set by the drift check"
  type        = string
  default     = null
}

variable "member_role_name" {
  description = "Role used in the deployment and log archive accounts, the drift check uses the read only one from the baseline"
  type        = string
  default     = "OrganizationAccountAccessRole"
}

variable "organization_name" {
  description = "Used in bucket and role names, keep it lowercase"
  type        = string
}

variable "deployment_account_id" {
  description = "Output of 01-account"
  type        = string
}

variable "log_archive_account" {
  description = "Name of the account from 01-account that keeps the organization trail"
  type        = string
  default     = "log-archive"
}

variable "github_repository" {
  description = "owner/name, or owner@id/name@id on repos with immutable OIDC subjects"
  type        = string
}

variable "github_default_branch" {
  type    = string
  default = "main"
}

variable "github_apply_environment" {
  description = "GitHub environment allowed to assume the apply role"
  type        = string
  default     = "production"
}

variable "state_noncurrent_version_days" {
  type    = number
  default = 90
}
