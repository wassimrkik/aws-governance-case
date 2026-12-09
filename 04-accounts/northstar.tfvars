organization_name = "northstar"
email_template    = "aws+%s@northstar.example"

accounts = {
  network = { ou = "Infrastructure", owner = "platform" }

  booking-dev  = { ou = "Workloads/Dev", owner = "booking" }
  booking-test = { ou = "Workloads/Test", owner = "booking" }
  booking-prod = { ou = "Workloads/Prod", owner = "booking" }

  flight-ops-prod = { ou = "Workloads/Prod", owner = "flight-ops" }

  policy-canary = { ou = "PolicyStaging", owner = "platform" }
}
