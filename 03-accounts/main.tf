data "aws_organizations_organization" "this" {}

# OUs are looked up by tag, so no remote state dependency on the organization layer
data "aws_organizations_organizational_unit_descendant_organizational_units" "all" {
  parent_id = local.root_id
}

data "aws_organizations_resource_tags" "ou" {
  for_each = toset(data.aws_organizations_organizational_unit_descendant_organizational_units.all.children[*].id)

  resource_id = each.value
}

module "accounts" {
  source = "../modules/account-vending"

  accounts       = var.accounts
  email_template = var.email_template
  ou_ids         = local.ou_ids
}
