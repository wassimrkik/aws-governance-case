variable "aws_region" {
  description = "Identity Center home region"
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

variable "permission_sets" {
  description = "See modules/identity-access"
  type = map(object({
    description      = string
    managed_policies = list(string)
    session_duration = optional(string, "PT4H")
  }))
  default = {}
}

variable "assignments" {
  type = list(object({
    group          = string
    permission_set = string
    ou             = string
  }))
  default = []
}

variable "tags" {
  type    = map(string)
  default = {}
}
