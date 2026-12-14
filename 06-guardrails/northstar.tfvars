organization_name = "northstar"

# SCPs inherit down the tree: booking-prod gets Root + Workloads + Workloads/Prod
attachments = {
  Root = ["deny-leave-org", "deny-root-user", "protect-security-services"]

  Workloads        = ["deny-iam-users", "restrict-regions", "require-permissions-boundary", "protect-platform-roles"]
  "Workloads/Prod" = ["require-owner-tag"]

  Sandbox   = ["restrict-regions"]
  Suspended = ["deny-all"]

  # new or changed SCPs go here first, then get promoted
  PolicyStaging = ["require-permissions-boundary", "protect-platform-roles"]
}
