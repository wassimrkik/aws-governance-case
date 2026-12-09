locals {
  log_archive_account_id = one([
    for a in data.aws_organizations_organization.this.non_master_accounts : a.id
    if a.name == var.log_archive_account
  ])

  # same names as in 03-baseline, which creates the bucket
  trail_name        = "${var.organization_name}-organization"
  trail_bucket_name = "${var.organization_name}-cloudtrail-${local.log_archive_account_id}"

  common_tags = merge(var.tags, {
    Organization = var.organization_name
    ManagedBy    = "terraform"
    Layer        = "audit"
  })
}
