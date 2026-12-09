# GitHub Actions uses OIDC: plan roles on PRs, apply roles on merge from the protected environment

locals {
  github_oidc_host = "token.actions.githubusercontent.com"

  plan_subjects = [
    "repo:${var.github_repository}:pull_request",
    "repo:${var.github_repository}:ref:refs/heads/${var.github_default_branch}",
  ]
  apply_subjects = [
    "repo:${var.github_repository}:environment:${var.github_apply_environment}",
  ]

  pipeline_plan_role_name    = "${var.organization_name}-pipeline-plan"
  pipeline_apply_role_name   = "${var.organization_name}-pipeline-apply"
  governance_plan_role_name  = "${var.organization_name}-governance-plan"
  governance_apply_role_name = "${var.organization_name}-governance-apply"

  # also covers the roles created in member accounts later
  member_role_pattern = "arn:aws:iam::*:role/${var.organization_name}-governance-*"
}

resource "aws_iam_openid_connect_provider" "github" {
  provider = aws.deployment

  url            = "https://${local.github_oidc_host}"
  client_id_list = ["sts.amazonaws.com"]

  # not checked by AWS anymore for GitHub but required by older providers
  thumbprint_list = [
    "6938fd4d98bab03faadb97b34396831e3780aea1",
    "1c58a3a8518e8759bf075b76b750d4f2df264fcd",
  ]
}

data "aws_iam_policy_document" "github_trust_plan" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.github_oidc_host}:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.github_oidc_host}:sub"
      values   = local.plan_subjects
    }
  }
}

data "aws_iam_policy_document" "github_trust_apply" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.github_oidc_host}:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.github_oidc_host}:sub"
      values   = local.apply_subjects
    }
  }
}

resource "aws_iam_role" "pipeline_plan" {
  provider = aws.deployment

  name                 = local.pipeline_plan_role_name
  description          = "GitHub Actions terraform plan"
  assume_role_policy   = data.aws_iam_policy_document.github_trust_plan.json
  max_session_duration = 3600
}

resource "aws_iam_role" "pipeline_apply" {
  provider = aws.deployment

  name                 = local.pipeline_apply_role_name
  description          = "GitHub Actions terraform apply"
  assume_role_policy   = data.aws_iam_policy_document.github_trust_apply.json
  max_session_duration = 3600
}

# plan reads the state and only writes lock files, wildcards stay inside the bucket and the org
#trivy:ignore:aws-iam-no-policy-wildcards
data "aws_iam_policy_document" "pipeline_plan" {
  statement {
    sid       = "ListStateBucket"
    actions   = ["s3:ListBucket"]
    resources = [aws_s3_bucket.state.arn]
  }

  statement {
    sid       = "ReadState"
    actions   = ["s3:GetObject"]
    resources = ["${aws_s3_bucket.state.arn}/*"]
  }

  statement {
    sid       = "ManageLockFiles"
    actions   = ["s3:PutObject", "s3:DeleteObject"]
    resources = ["${aws_s3_bucket.state.arn}/*.tflock"]
  }

  statement {
    sid       = "UseStateKey"
    actions   = ["kms:Decrypt", "kms:Encrypt", "kms:GenerateDataKey"]
    resources = [aws_kms_key.state.arn]
  }

  statement {
    sid       = "AssumeReadOnlyGovernanceRoles"
    actions   = ["sts:AssumeRole", "sts:TagSession"]
    resources = ["arn:aws:iam::*:role/${local.governance_plan_role_name}"]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceOrgID"
      values   = [data.aws_organizations_organization.this.id]
    }
  }
}

# wildcards are objects of the state bucket and roles inside the org only
#trivy:ignore:aws-iam-no-policy-wildcards
data "aws_iam_policy_document" "pipeline_apply" {
  statement {
    sid       = "ListStateBucket"
    actions   = ["s3:ListBucket"]
    resources = [aws_s3_bucket.state.arn]
  }

  statement {
    sid       = "ReadWriteState"
    actions   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
    resources = ["${aws_s3_bucket.state.arn}/*"]
  }

  statement {
    sid       = "UseStateKey"
    actions   = ["kms:Decrypt", "kms:Encrypt", "kms:GenerateDataKey"]
    resources = [aws_kms_key.state.arn]
  }

  statement {
    sid       = "AssumeGovernanceRoles"
    actions   = ["sts:AssumeRole", "sts:TagSession"]
    resources = [local.member_role_pattern]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceOrgID"
      values   = [data.aws_organizations_organization.this.id]
    }
  }
}

resource "aws_iam_role_policy" "pipeline_plan" {
  provider = aws.deployment

  name   = "governance-plan"
  role   = aws_iam_role.pipeline_plan.id
  policy = data.aws_iam_policy_document.pipeline_plan.json
}

resource "aws_iam_role_policy" "pipeline_apply" {
  provider = aws.deployment

  name   = "governance-apply"
  role   = aws_iam_role.pipeline_apply.id
  policy = data.aws_iam_policy_document.pipeline_apply.json
}

# the baseline StackSet is run from the deployment account, by the pipeline roles themselves
resource "aws_iam_role_policy_attachment" "pipeline_plan_baseline" {
  provider = aws.deployment
  for_each = toset([
    "arn:aws:iam::aws:policy/AWSOrganizationsReadOnlyAccess",
    "arn:aws:iam::aws:policy/AWSCloudFormationReadOnlyAccess",
  ])

  role       = aws_iam_role.pipeline_plan.name
  policy_arn = each.value
}

resource "aws_iam_role_policy_attachment" "pipeline_apply_baseline" {
  provider = aws.deployment
  for_each = toset([
    "arn:aws:iam::aws:policy/AWSOrganizationsReadOnlyAccess",
    "arn:aws:iam::aws:policy/AWSCloudFormationFullAccess",
  ])

  role       = aws_iam_role.pipeline_apply.name
  policy_arn = each.value
}

# needs aws cloudformation activate-organizations-access in the management account first
resource "aws_organizations_delegated_administrator" "stacksets" {
  provider = aws.management

  account_id        = var.deployment_account_id
  service_principal = "member.org.stacksets.cloudformation.amazonaws.com"
}

# Management account roles, only trusted by the pipeline roles above.

data "aws_iam_policy_document" "trust_from_pipeline_plan" {
  statement {
    actions = ["sts:AssumeRole", "sts:TagSession"]

    principals {
      type = "AWS"
      identifiers = [
        aws_iam_role.pipeline_plan.arn,
        aws_iam_role.pipeline_apply.arn, # apply jobs run a plan first
      ]
    }
  }
}

data "aws_iam_policy_document" "trust_from_pipeline_apply" {
  statement {
    actions = ["sts:AssumeRole", "sts:TagSession"]

    principals {
      type        = "AWS"
      identifiers = [aws_iam_role.pipeline_apply.arn]
    }
  }
}

resource "aws_iam_role" "governance_plan" {
  provider = aws.management

  name                 = local.governance_plan_role_name
  description          = "Read only access to Organizations and Identity Center"
  assume_role_policy   = data.aws_iam_policy_document.trust_from_pipeline_plan.json
  max_session_duration = 3600
}

resource "aws_iam_role_policy_attachment" "governance_plan" {
  provider = aws.management
  for_each = toset([
    "arn:aws:iam::aws:policy/AWSOrganizationsReadOnlyAccess",
    "arn:aws:iam::aws:policy/AWSSSOReadOnly",
    "arn:aws:iam::aws:policy/AWSSSODirectoryReadOnly",
    # the drift check also reads the bootstrap: governance roles and the trail
    "arn:aws:iam::aws:policy/IAMReadOnlyAccess",
    "arn:aws:iam::aws:policy/AWSCloudTrail_ReadOnlyAccess",
  ])

  role       = aws_iam_role.governance_plan.name
  policy_arn = each.value
}

# AWSSSOReadOnly covers identitystore Describe and List, not the group lookup terraform uses
resource "aws_iam_role_policy" "governance_plan_identitystore" {
  provider = aws.management

  name = "identitystore-lookups"
  role = aws_iam_role.governance_plan.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = "identitystore:GetGroupId"
      Resource = [
        "arn:aws:identitystore::${data.aws_organizations_organization.this.master_account_id}:identitystore/*",
        "arn:aws:identitystore:::group/*",
      ]
    }]
  })
}

resource "aws_iam_role" "governance_apply" {
  provider = aws.management

  name                 = local.governance_apply_role_name
  description          = "Manage OUs, SCPs, accounts and Identity Center assignments"
  assume_role_policy   = data.aws_iam_policy_document.trust_from_pipeline_apply.json
  max_session_duration = 3600
}

resource "aws_iam_role_policy_attachment" "governance_apply" {
  provider = aws.management
  for_each = toset([
    "arn:aws:iam::aws:policy/AWSOrganizationsFullAccess",
    "arn:aws:iam::aws:policy/AWSSSOMasterAccountAdministrator",
    "arn:aws:iam::aws:policy/AWSSSODirectoryReadOnly",
  ])

  role       = aws_iam_role.governance_apply.name
  policy_arn = each.value
}

# explicit deny on top of the managed policies, closing an account stays manual
data "aws_iam_policy_document" "governance_apply_guardrails" {
  statement {
    sid    = "DenyDestructiveOrganizationActions"
    effect = "Deny"
    actions = [
      "organizations:CloseAccount",
      "organizations:RemoveAccountFromOrganization",
      "organizations:LeaveOrganization",
      "organizations:DeleteOrganization",
      "organizations:DisableAWSServiceAccess",
      "organizations:DeregisterDelegatedAdministrator",
    ]
    resources = ["*"]
  }
}

resource "aws_iam_role_policy" "governance_apply_guardrails" {
  provider = aws.management

  name   = "deny-destructive-actions"
  role   = aws_iam_role.governance_apply.id
  policy = data.aws_iam_policy_document.governance_apply_guardrails.json
}
