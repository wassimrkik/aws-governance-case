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

variable "attachments" {
  description = "OU path (or Root) => SCPs to attach, names are the files in scps/ without .json"
  type        = map(list(string))
  default     = {}

  validation {
    # AWS allows 5 per target and FullAWSAccess takes one
    condition     = alltrue([for names in values(var.attachments) : length(names) <= 4])
    error_message = "At most 4 SCPs per OU."
  }
}

variable "tags" {
  type    = map(string)
  default = {}
}
