variable "accounts" {
  description = "Accounts to create, e.g. booking-prod = { ou = \"Workloads/Prod\", owner = \"booking\" }"
  type = map(object({
    ou    = string
    owner = string
    email = optional(string) # defaults to email_template
    name  = optional(string) # defaults to the key
    tags  = optional(map(string), {})
  }))

  validation {
    condition     = alltrue([for k in keys(var.accounts) : can(regex("^[a-z][a-z0-9-]+$", k))])
    error_message = "Account keys must be lowercase letters, digits and hyphens."
  }
}

variable "email_template" {
  description = "Root email with a %s for the account key, e.g. aws+%s@example.com"
  type        = string
}

variable "ou_ids" {
  description = "OU path => OU ID"
  type        = map(string)
}

variable "tags" {
  type    = map(string)
  default = {}
}
