# accounts the platform needs before the pipeline can vend any other

data "aws_organizations_organization" "this" {}

data "aws_organizations_organizational_units" "top_level" {
  parent_id = data.aws_organizations_organization.this.roots[0].id
}

locals {
  top_level_ou_ids = {
    for ou in data.aws_organizations_organizational_units.top_level.children : ou.name => ou.id
  }

  parent_ou_id   = lookup(local.top_level_ou_ids, var.parent_ou_name, null)
  security_ou_id = lookup(local.top_level_ou_ids, var.security_ou_name, null)
}

# holds the state and the pipeline roles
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

# the baseline sends the AWS Config recordings to log-archive, so it exists before the baseline runs
resource "aws_organizations_account" "security" {
  for_each = var.security_accounts

  name      = each.key
  email     = each.value
  parent_id = local.security_ou_id

  role_name                  = "OrganizationAccountAccessRole"
  iam_user_access_to_billing = "DENY"
  close_on_deletion          = false

  tags = {
    AccountKey = each.key
    Owner      = "security"
    OUPath     = var.security_ou_name
  }

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [role_name, iam_user_access_to_billing]

    precondition {
      condition     = local.security_ou_id != null
      error_message = "OU ${var.security_ou_name} not found, apply the organization layer first."
    }
  }
}
