variable "aws_region" {
  type    = string
  default = "eu-west-1"
}

variable "aws_profile" {
  type    = string
  default = null
}

variable "organization_name" {
  type = string
}

variable "account_name" {
  type    = string
  default = "deployment"
}

variable "account_email" {
  description = "Root email of the deployment account"
  type        = string
}

variable "parent_ou_name" {
  description = "Top level OU for the account, created by the organization layer"
  type        = string
  default     = "Infrastructure"
}

variable "security_accounts" {
  description = "Account name => root email, e.g. log-archive and security-tooling"
  type        = map(string)
}

variable "security_ou_name" {
  type    = string
  default = "Security"
}
