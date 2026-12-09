locals {
  root_id = data.aws_organizations_organization.this.roots[0].id

  ou_ids = {
    for id, t in data.aws_organizations_resource_tags.ou :
    t.tags["OUPath"] => id
    if contains(keys(t.tags), "OUPath")
  }

  targets = merge(local.ou_ids, { Root = local.root_id })

  attachments = merge([
    for target, names in var.attachments : {
      for name in names : "${target}|${name}" => { target = target, policy = name }
    }
  ]...)

  common_tags = merge(var.tags, {
    Organization = var.organization_name
    ManagedBy    = "terraform"
    Layer        = "guardrails"
  })
}
