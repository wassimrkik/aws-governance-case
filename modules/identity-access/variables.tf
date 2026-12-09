variable "instance_arn" {
  type = string
}

variable "permission_sets" {
  description = "Permission sets keyed by name"
  type = map(object({
    description      = string
    managed_policies = list(string)
    session_duration = optional(string, "PT4H")
  }))
}

variable "assignments" {
  description = "Group gets the permission set on every account under the OU"
  type = list(object({
    group          = string
    permission_set = string
    ou             = string
  }))
  default = []
}

variable "group_ids" {
  description = "Group name => identity store group ID"
  type        = map(string)
}

variable "accounts_by_ou" {
  description = "OU path => account IDs under it (nested OUs included)"
  type        = map(list(string))
}
