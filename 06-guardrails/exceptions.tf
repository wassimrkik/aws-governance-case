# accounts exempt from one SCP until a date, the pull request is the approval

locals {
  exceptions = [
    {
      account = "booking-dev"
      scp     = "restrict-regions"
      reason  = "Failover test of the booking API in us-east-1"
      expires = "2027-01-15"
    },
  ]

  # an exception past its date drops out on the next plan
  active_exceptions = [
    for e in local.exceptions : e
    if timecmp("${e.expires}T23:59:59Z", plantimestamp()) > 0
  ]

  exempt_accounts = {
    for e in local.active_exceptions : e.scp => local.account_ids[e.account]...
  }
}
