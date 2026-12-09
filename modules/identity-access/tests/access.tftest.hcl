mock_provider "aws" {}

variables {
  instance_arn = "arn:aws:sso:::instance/ssoins-0000000000000000"

  group_ids = {
    platform   = "11111111-1111-1111-1111-111111111111"
    developers = "22222222-2222-2222-2222-222222222222"
  }

  accounts_by_ou = {
    "Workloads"      = ["111111111111", "222222222222"]
    "Workloads/Dev"  = ["111111111111"]
    "Workloads/Prod" = ["222222222222"]
  }

  permission_sets = {
    Admin = {
      description      = "admin"
      managed_policies = ["arn:aws:iam::aws:policy/AdministratorAccess"]
    }
    ReadOnly = {
      description      = "read only"
      managed_policies = ["arn:aws:iam::aws:policy/ReadOnlyAccess"]
    }
  }

  assignments = [
    { group = "platform", permission_set = "Admin", ou = "Workloads" },
    { group = "developers", permission_set = "ReadOnly", ou = "Workloads/Prod" },
  ]
}

run "expands_ou_to_accounts" {
  command = plan

  assert {
    condition     = length(aws_ssoadmin_account_assignment.this) == 3
    error_message = "expected platform on both accounts and developers on prod"
  }

  assert {
    condition     = !contains(keys(aws_ssoadmin_account_assignment.this), "developers|ReadOnly|111111111111")
    error_message = "developers should not get access to dev from a prod assignment"
  }
}

run "new_account_gets_ou_access" {
  command = plan

  variables {
    accounts_by_ou = {
      "Workloads"      = ["111111111111", "222222222222", "333333333333"]
      "Workloads/Dev"  = ["111111111111"]
      "Workloads/Prod" = ["222222222222", "333333333333"]
    }
  }

  assert {
    condition     = contains(keys(aws_ssoadmin_account_assignment.this), "platform|Admin|333333333333")
    error_message = "new account missing the Workloads assignment"
  }

  assert {
    condition     = contains(keys(aws_ssoadmin_account_assignment.this), "developers|ReadOnly|333333333333")
    error_message = "new account missing the Workloads/Prod assignment"
  }
}

run "overlapping_ous" {
  command = plan

  variables {
    assignments = [
      { group = "platform", permission_set = "Admin", ou = "Workloads" },
      { group = "platform", permission_set = "Admin", ou = "Workloads/Prod" },
    ]
  }

  assert {
    condition     = length(aws_ssoadmin_account_assignment.this) == 2
    error_message = "same grant through two OUs should not be duplicated"
  }
}
