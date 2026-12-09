organization_name = "northstar"

# the root email template is not in git, the pipeline gets it from a repository variable
# the test organization is capped at 5 accounts, the commented ones wait for the quota increase
accounts = {
  # network = { ou = "Infrastructure", owner = "platform" }

  booking-dev = { ou = "Workloads/Dev", owner = "booking" }
  # booking-test = { ou = "Workloads/Test", owner = "booking" }
  # booking-prod = { ou = "Workloads/Prod", owner = "booking" }

  # flight-ops-prod = { ou = "Workloads/Prod", owner = "flight-ops" }

  policy-canary = { ou = "PolicyStaging", owner = "platform" }
}
