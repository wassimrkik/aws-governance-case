mock_provider "aws" {
  override_data {
    target = data.aws_organizations_organization.this
    values = {
      roots = [{ id = "r-ab12" }]
      non_master_accounts = [
        { id = "111111111111", name = "booking-dev" },
        { id = "222222222222", name = "booking-test" },
      ]
    }
  }

  override_data {
    target = data.aws_organizations_organizational_unit_descendant_organizational_units.all
    values = { children = [] }
  }
}

variables {
  organization_name = "northstar"
  attachments       = { Root = ["restrict-regions", "deny-iam-users"] }
}

run "active_exception_exempts_the_account" {
  command = plan

  variables {
    exceptions = [{
      account = "booking-dev"
      scp     = "restrict-regions"
      reason  = "test"
      expires = formatdate("YYYY-MM-DD", timeadd(timestamp(), "240h"))
    }]
  }

  assert {
    condition     = jsondecode(aws_organizations_policy.scp["restrict-regions.json"].content).Statement[0].Condition.StringNotEquals["aws:PrincipalAccount"] == ["111111111111"]
    error_message = "the account should be exempt from the SCP"
  }

  assert {
    condition     = contains(keys(jsondecode(aws_organizations_policy.scp["restrict-regions.json"].content).Statement[0].Condition.StringNotEquals), "aws:RequestedRegion")
    error_message = "the original condition of the SCP should be kept"
  }

  assert {
    condition     = !strcontains(aws_organizations_policy.scp["deny-iam-users.json"].content, "aws:PrincipalAccount")
    error_message = "other SCPs should not change"
  }
}

run "expired_exception_is_dropped" {
  command = plan

  variables {
    exceptions = [{
      account = "booking-dev"
      scp     = "restrict-regions"
      reason  = "test"
      expires = "2020-01-01"
    }]
  }

  assert {
    condition     = !strcontains(aws_organizations_policy.scp["restrict-regions.json"].content, "aws:PrincipalAccount")
    error_message = "an expired exception should not exempt anyone"
  }

  assert {
    condition     = length(output.active_exceptions) == 0
    error_message = "an expired exception should not be listed as active"
  }
}

run "exception_longer_than_90_days_is_refused" {
  command = plan

  variables {
    exceptions = [{
      account = "booking-dev"
      scp     = "restrict-regions"
      reason  = "test"
      expires = formatdate("YYYY-MM-DD", timeadd(timestamp(), "4800h"))
    }]
  }

  expect_failures = [aws_organizations_policy.scp]
}

run "scp_created_by_hand_is_reported" {
  command = apply

  variables {
    report_unmanaged = true
    exceptions       = []
  }

  override_data {
    target = data.aws_organizations_policies.scp
    values = { ids = ["p-FullAWSAccess", "p-byhand01"] }
  }

  expect_failures = [output.unmanaged_scps_checked]
}
