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

output "unmanaged_scps" {
  value = local.unmanaged_scps

  precondition {
    condition     = !var.report_unmanaged || length(local.unmanaged_scps) == 0
    error_message = "SCPs not in scps/: ${join(", ", local.unmanaged_scps)}. Add a file and import them, or delete them."
  }
}
