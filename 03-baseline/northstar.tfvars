organization_name = "northstar"

# Suspended is left out, its deny-all SCP blocks the deployment
target_ous = [
  "PolicyStaging", # template changes land here first
  "Security",
  "Infrastructure",
  "Workloads",
  "Sandbox",
]
