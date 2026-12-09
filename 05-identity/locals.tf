locals {
  root_id           = data.aws_organizations_organization.this.roots[0].id
  instance_arn      = data.aws_ssoadmin_instances.this.arns[0]
  identity_store_id = data.aws_ssoadmin_instances.this.identity_store_ids[0]

  ou_ids = {
    for id, t in data.aws_organizations_resource_tags.ou :
    t.tags["OUPath"] => id
    if contains(keys(t.tags), "OUPath")
  }

  # active accounts under each OU, nested OUs included
  accounts_by_ou = {
    for path, d in data.aws_organizations_organizational_unit_descendant_accounts.ou :
    path => [for a in d.accounts : a.id if a.status == "ACTIVE"]
  }

  common_tags = merge(var.tags, {
    Organization = var.organization_name
    ManagedBy    = "terraform"
    Layer        = "identity"
  })
}
