data "aws_organizations_organization" "this" {}

module "ou_tree" {
  source = "../modules/ou-tree"

  parent_id            = local.root_id
  organizational_units = var.organizational_units
}
