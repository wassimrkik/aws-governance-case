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

  # decoded and encoded again to minify, SCPs are limited to 5120 characters
  content = local.scp_content[trimsuffix(each.value, ".json")]

  lifecycle {
    precondition {
      condition = alltrue([
        for e in local.exceptions :
        can(regex("^\\d{4}-\\d{2}-\\d{2}$", e.expires)) &&
        timecmp("${e.expires}T00:00:00Z", timeadd(plantimestamp(), "2160h")) < 0
      ])
      error_message = "An exception expires on a YYYY-MM-DD date at most 90 days away."
    }
  }
}

resource "aws_organizations_policy_attachment" "scp" {
  for_each = local.attachments

  policy_id = aws_organizations_policy.scp["${each.value.policy}.json"].id
  target_id = local.targets[each.value.target]
}
