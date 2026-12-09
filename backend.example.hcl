# copy to <layer>/backend.local.hcl, then terraform init -backend-config=backend.local.hcl
bucket = "northstar-tfstate-111111111111"

assume_role = {
  role_arn     = "arn:aws:iam::111111111111:role/OrganizationAccountAccessRole"
  session_name = "terraform-state-admin"
}
