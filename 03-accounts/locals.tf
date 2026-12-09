locals {
  root_id = data.aws_organizations_organization.this.roots[0].id

  # OU path => OU ID from the OUPath tag set by the ou-tree module
  ou_ids = {
    for id, t in data.aws_organizations_resource_tags.ou :
    t.tags["OUPath"] => id
    if contains(keys(t.tags), "OUPath")
  }

  common_tags = merge(var.tags, {
    Organization = var.organization_name
    ManagedBy    = "terraform"
    Layer        = "accounts"
  })
}
