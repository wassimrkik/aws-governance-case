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

  account_ids = {
    for a in data.aws_organizations_organization.this.non_master_accounts : a.name => a.id
  }

  scp_docs = {
    for f in fileset("${path.module}/scps", "*.json") :
    trimsuffix(f, ".json") => jsondecode(file("${path.module}/scps/${f}"))
  }

  # exempt accounts are added as a condition on every statement of the SCP
  scp_content = {
    for name, doc in local.scp_docs : name => !contains(keys(local.exempt_accounts), name) ? jsonencode(doc) : jsonencode(merge(doc, {
      Statement = [
        for s in doc.Statement : merge(s, {
          Condition = merge(try(s.Condition, {}), {
            StringNotEquals = merge(try(s.Condition.StringNotEquals, {}), {
              "aws:PrincipalAccount" = lookup(local.exempt_accounts, name, [])
            })
          })
        })
      ]
    }))
  }

  common_tags = merge(var.tags, {
    Organization = var.organization_name
    ManagedBy    = "terraform"
    Layer        = "guardrails"
  })
}
