organization_name = "northstar"

permission_sets = {
  PlatformAdmin = {
    description      = "Platform team admin"
    managed_policies = ["arn:aws:iam::aws:policy/AdministratorAccess"]
    session_duration = "PT1H"
  }
  Developer = {
    description      = "Workload teams"
    managed_policies = ["arn:aws:iam::aws:policy/PowerUserAccess"]
  }
  ReadOnly = {
    description      = "Read only"
    managed_policies = ["arn:aws:iam::aws:policy/ReadOnlyAccess"]
    session_duration = "PT8H"
  }
  SecurityAudit = {
    description      = "Security team"
    managed_policies = ["arn:aws:iam::aws:policy/SecurityAudit"]
    session_duration = "PT8H"
  }
  Devops = {
    description      = "Devops team"
    managed_policies = ["arn:aws:iam::aws:policy/AdministratorAccess"]
    session_duration = "PT1H"
  }
}

# groups are synced from Entra ID
assignments = [
  { group = "aws-platform", permission_set = "PlatformAdmin", ou = "Infrastructure" },
  { group = "aws-platform", permission_set = "ReadOnly", ou = "Workloads" },

  { group = "aws-security", permission_set = "PlatformAdmin", ou = "Security" },
  { group = "aws-security", permission_set = "SecurityAudit", ou = "Workloads" },

  { group = "aws-developers", permission_set = "Developer", ou = "Workloads/Dev" },
  { group = "aws-developers", permission_set = "Developer", ou = "Workloads/Test" },
  { group = "aws-developers", permission_set = "ReadOnly", ou = "Workloads/Prod" },
  { group = "aws-developers", permission_set = "PlatformAdmin", ou = "Sandbox" },
  { group = "aws-devops", permission_set = "Devops", ou = "Workloads/Dev" },
]
