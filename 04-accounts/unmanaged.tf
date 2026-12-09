# an account created by hand fails the daily drift plan, which opens an issue

variable "report_unmanaged" {
  description = "Set by the drift check"
  type        = bool
  default     = false
}

variable "bootstrap_accounts" {
  description = "Accounts created in the bootstrap"
  type        = list(string)
  default     = ["deployment", "log-archive", "security-tooling"]
}

locals {
  unmanaged_accounts = setsubtract(
    [for a in data.aws_organizations_organization.this.non_master_accounts : a.name if a.status == "ACTIVE"],
    concat(var.bootstrap_accounts, [for k, a in var.accounts : coalesce(a.name, k)]),
  )
}

# the value is fixed, a list kept in the state would show as drift a second time
output "unmanaged_accounts_checked" {
  value = true

  precondition {
    condition     = !var.report_unmanaged || length(local.unmanaged_accounts) == 0
    error_message = "Accounts not in the accounts list: ${join(", ", local.unmanaged_accounts)}. Add a line and import them."
  }
}
