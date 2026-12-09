output "organization_id" {
  value = data.aws_organizations_organization.this.id
}

output "root_id" {
  value = local.root_id
}

# quick way to check SCPs are enabled on the root
output "enabled_policy_types" {
  value = [for p in data.aws_organizations_organization.this.roots[0].policy_types : p.type if p.status == "ENABLED"]
}

output "ou_ids" {
  value = module.ou_tree.ou_ids
}
