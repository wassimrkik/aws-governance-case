organization_name = "northstar"

# Config is delegated to the log archive account, see the bootstrap README
config_aggregator = true

# Suspended is left out, its deny-all SCP blocks the deployment
target_ous = [
  "PolicyStaging", # template changes land here first
  "Security",
  "Infrastructure",
  "Workloads",
  "Sandbox",
]
