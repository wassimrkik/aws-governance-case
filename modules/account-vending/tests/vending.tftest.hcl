mock_provider "aws" {}

variables {
  email_template = "aws+%s@northstar.example"
  ou_ids = {
    "Workloads/Dev"  = "ou-ab12-11111111"
    "Workloads/Prod" = "ou-ab12-22222222"
    "Suspended"      = "ou-ab12-99999999"
  }
  accounts = {
    booking-dev  = { ou = "Workloads/Dev", owner = "booking" }
    booking-prod = { ou = "Workloads/Prod", owner = "booking", email = "root-booking@northstar.example" }
  }
}

run "defaults" {
  command = plan

  assert {
    condition     = aws_organizations_account.this["booking-dev"].email == "aws+booking-dev@northstar.example"
    error_message = "email should come from the template"
  }

  assert {
    condition     = aws_organizations_account.this["booking-dev"].parent_id == "ou-ab12-11111111"
    error_message = "wrong OU"
  }

  assert {
    condition     = aws_organizations_account.this["booking-prod"].email == "root-booking@northstar.example"
    error_message = "explicit email should win"
  }
}

run "move_to_suspended" {
  command = plan

  variables {
    accounts = {
      booking-dev = { ou = "Suspended", owner = "booking" }
    }
  }

  assert {
    condition     = aws_organizations_account.this["booking-dev"].parent_id == "ou-ab12-99999999"
    error_message = "account should move to Suspended"
  }
}

run "unknown_ou" {
  command = plan

  variables {
    accounts = {
      booking-dev = { ou = "Workloads/Nowhere", owner = "booking" }
    }
  }

  expect_failures = [aws_organizations_account.this]
}
