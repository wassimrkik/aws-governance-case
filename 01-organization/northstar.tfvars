organization_name = "northstar"

organizational_units = [
  "Security",       # log archive, security tooling
  "Infrastructure", # deployment, network, shared services

  "Workloads",
  "Workloads/Dev",
  "Workloads/Test",
  "Workloads/Prod",

  "Sandbox",
  "PolicyStaging", # new SCPs are tried here first
  "Suspended",     # deny-all, accounts wait here before closure
]
