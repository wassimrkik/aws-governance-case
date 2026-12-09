locals {
  policy_attachments = merge([
    for name, ps in var.permission_sets : {
      for arn in ps.managed_policies : "${name}|${arn}" => { permission_set = name, policy_arn = arn }
    }
  ]...)

  # Identity Center has no OU level assignment, so expand each line to one per account
  assignments = merge([
    for a in var.assignments : {
      for account_id in var.accounts_by_ou[a.ou] :
      "${a.group}|${a.permission_set}|${account_id}" => merge(a, { account_id = account_id })
    }
  ]...)
}

resource "aws_ssoadmin_permission_set" "this" {
  for_each = var.permission_sets

  instance_arn     = var.instance_arn
  name             = each.key
  description      = each.value.description
  session_duration = each.value.session_duration
}

resource "aws_ssoadmin_managed_policy_attachment" "this" {
  for_each = local.policy_attachments

  instance_arn       = var.instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.this[each.value.permission_set].arn
  managed_policy_arn = each.value.policy_arn
}

# groups only, no direct user assignments
resource "aws_ssoadmin_account_assignment" "this" {
  for_each = local.assignments

  instance_arn       = var.instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.this[each.value.permission_set].arn

  principal_type = "GROUP"
  principal_id   = var.group_ids[each.value.group]

  target_type = "AWS_ACCOUNT"
  target_id   = each.value.account_id

  depends_on = [aws_ssoadmin_managed_policy_attachment.this]
}
