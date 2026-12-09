# created by hand once, it holds the state and the pipeline roles

data "aws_organizations_organization" "this" {}

data "aws_organizations_organizational_units" "top_level" {
  parent_id = data.aws_organizations_organization.this.roots[0].id
}

locals {
  parent_ou_id = one([
    for ou in data.aws_organizations_organizational_units.top_level.children : ou.id
    if ou.name == var.parent_ou_name
  ])
}

resource "aws_organizations_account" "deployment" {
  name      = var.account_name
  email     = var.account_email
  parent_id = local.parent_ou_id

  # 02-foundation assumes this role to create the bucket and the roles
  role_name                  = "OrganizationAccountAccessRole"
  iam_user_access_to_billing = "DENY"
  close_on_deletion          = false

  tags = {
    AccountType = "deployment"
  }

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [role_name, iam_user_access_to_billing]

    precondition {
      condition     = local.parent_ou_id != null
      error_message = "OU ${var.parent_ou_name} not found, apply the organization layer first."
    }
  }
}
