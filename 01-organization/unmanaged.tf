# an OU created by hand fails the daily drift plan, which opens an issue

variable "report_unmanaged" {
  description = "Set by the drift check"
  type        = bool
  default     = false
}

data "aws_organizations_organizational_unit_descendant_organizational_units" "all" {
  parent_id = local.root_id
}

locals {
  unmanaged_ous = setsubtract(
    data.aws_organizations_organizational_unit_descendant_organizational_units.all.children[*].id,
    values(module.ou_tree.ou_ids),
  )
}

# the value is fixed, a list kept in the state would show as drift a second time
output "unmanaged_ous_checked" {
  value = true

  precondition {
    condition     = !var.report_unmanaged || length(local.unmanaged_ous) == 0
    error_message = "OUs not in organizational_units: ${join(", ", local.unmanaged_ous)}. Add a path and import them, or delete them."
  }
}
