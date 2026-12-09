variable "aws_region" {
  type    = string
  default = "eu-west-1"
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

variable "organizational_units" {
  description = "OU paths, see modules/ou-tree"
  type        = list(string)
}

variable "tags" {
  type    = map(string)
  default = {}
}
