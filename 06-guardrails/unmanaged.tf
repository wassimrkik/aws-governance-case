# an SCP created by hand fails the daily drift plan, which opens an issue

variable "report_unmanaged" {
  description = "Set by the drift check"
  type        = bool
  default     = false
}

data "aws_organizations_policies" "scp" {
  filter = "SERVICE_CONTROL_POLICY"
}

locals {
  unmanaged_scps = setsubtract(
    data.aws_organizations_policies.scp.ids,
    concat(["p-FullAWSAccess"], [for p in aws_organizations_policy.scp : p.id]),
  )
}

# the value is fixed, a list kept in the state would show as drift a second time
output "unmanaged_scps_checked" {
  value = true

  precondition {
    condition     = !var.report_unmanaged || length(local.unmanaged_scps) == 0
    error_message = "SCPs not in scps/: ${join(", ", local.unmanaged_scps)}. Add a file and import them, or delete them."
  }
}
