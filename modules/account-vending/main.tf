resource "aws_organizations_account" "this" {
  for_each = var.accounts

  name      = coalesce(each.value.name, each.key)
  email     = coalesce(each.value.email, format(var.email_template, each.key))
  parent_id = lookup(var.ou_ids, each.value.ou, null)

  role_name                  = "OrganizationAccountAccessRole"
  iam_user_access_to_billing = "DENY"
  close_on_deletion          = false

  tags = merge(var.tags, each.value.tags, {
    AccountKey = each.key
    Owner      = each.value.owner
    OUPath     = each.value.ou
  })

  lifecycle {
    # to retire an account move it to Suspended, closing stays manual
    prevent_destroy = true

    # not returned by the API after creation
    ignore_changes = [role_name, iam_user_access_to_billing]

    precondition {
      condition     = contains(keys(var.ou_ids), each.value.ou)
      error_message = "OU ${each.value.ou} does not exist."
    }
  }
}
