# deny-only SCPs on top of FullAWSAccess, the SCP policy type has to be enabled on the root first

data "aws_organizations_organization" "this" {}

data "aws_organizations_organizational_unit_descendant_organizational_units" "all" {
  parent_id = local.root_id
}

data "aws_organizations_resource_tags" "ou" {
  for_each = toset(data.aws_organizations_organizational_unit_descendant_organizational_units.all.children[*].id)

  resource_id = each.value
}

# one policy per file in scps/, attached or not
resource "aws_organizations_policy" "scp" {
  for_each = fileset("${path.module}/scps", "*.json")

  name = trimsuffix(each.value, ".json")
  type = "SERVICE_CONTROL_POLICY"

  # decode/encode to minify, SCPs are limited to 5120 characters
  content = jsonencode(jsondecode(file("${path.module}/scps/${each.value}")))
}

resource "aws_organizations_policy_attachment" "scp" {
  for_each = local.attachments

  policy_id = aws_organizations_policy.scp["${each.value.policy}.json"].id
  target_id = local.targets[each.value.target]
}
