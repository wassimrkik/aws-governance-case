data "aws_organizations_organization" "this" {}

data "aws_ssoadmin_instances" "this" {}

data "aws_organizations_organizational_unit_descendant_organizational_units" "all" {
  parent_id = local.root_id
}

data "aws_organizations_resource_tags" "ou" {
  for_each = toset(data.aws_organizations_organizational_unit_descendant_organizational_units.all.children[*].id)

  resource_id = each.value
}

data "aws_organizations_organizational_unit_descendant_accounts" "ou" {
  for_each = local.ou_ids

  parent_id = each.value
}

# groups come from the IdP through SCIM, they are only looked up here
data "aws_identitystore_group" "this" {
  for_each = toset(var.assignments[*].group)

  identity_store_id = local.identity_store_id

  alternate_identifier {
    unique_attribute {
      attribute_path  = "DisplayName"
      attribute_value = each.value
    }
  }
}

module "access" {
  source = "../modules/identity-access"

  instance_arn    = local.instance_arn
  permission_sets = var.permission_sets
  assignments     = var.assignments
  accounts_by_ou  = local.accounts_by_ou
  group_ids       = { for name, g in data.aws_identitystore_group.this : name => g.group_id }
}
