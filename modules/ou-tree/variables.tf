variable "parent_id" {
  description = "Root or OU ID to build the tree under"
  type        = string
}

variable "organizational_units" {
  description = "OU paths, e.g. [\"Workloads\", \"Workloads/Prod\"]"
  type        = list(string)

  validation {
    condition     = alltrue([for p in var.organizational_units : length(split("/", p)) <= 3])
    error_message = "Only 3 levels of OUs are supported."
  }

  validation {
    condition = alltrue([
      for p in var.organizational_units :
      dirname(p) == "." || contains(var.organizational_units, dirname(p))
    ])
    error_message = "A nested OU needs its parent in the list as well."
  }
}

variable "tags" {
  type    = map(string)
  default = {}
}
