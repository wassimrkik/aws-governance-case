locals {
  root_id = data.aws_organizations_organization.this.roots[0].id

  ou_ids = {
    for id, t in data.aws_organizations_resource_tags.ou :
    t.tags["OUPath"] => id
    if contains(keys(t.tags), "OUPath")
  }

  log_archive_account_id = one([
    for a in data.aws_organizations_organization.this.non_master_accounts : a.id
    if a.name == var.log_archive.account
  ])

  config_bucket_name = "${var.organization_name}-config-${local.log_archive_account_id}"

  # the trail itself is created in 07-audit, from the management account
  trail_name        = "${var.organization_name}-organization"
  trail_bucket_name = "${var.organization_name}-cloudtrail-${local.log_archive_account_id}"

  common_tags = merge(var.tags, {
    Organization = var.organization_name
    ManagedBy    = "terraform"
    Layer        = "baseline"
  })
}
