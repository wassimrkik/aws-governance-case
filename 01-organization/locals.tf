locals {
  root_id = data.aws_organizations_organization.this.roots[0].id

  common_tags = merge(var.tags, {
    Organization = var.organization_name
    ManagedBy    = "terraform"
    Layer        = "organization"
  })
}
