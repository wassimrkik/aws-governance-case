# owned by the deployment account as StackSets delegated administrator, one stack per account in the target OUs

data "aws_caller_identity" "current" {}

data "aws_organizations_organization" "this" {}

data "aws_organizations_organizational_unit_descendant_organizational_units" "all" {
  parent_id = local.root_id
}

data "aws_organizations_resource_tags" "ou" {
  for_each = toset(data.aws_organizations_organizational_unit_descendant_organizational_units.all.children[*].id)

  resource_id = each.value
}

resource "aws_cloudformation_stack_set" "baseline" {
  name             = "${var.organization_name}-account-baseline"
  description      = "Settings every account starts with"
  permission_model = "SERVICE_MANAGED"
  call_as          = "DELEGATED_ADMIN"
  capabilities     = ["CAPABILITY_NAMED_IAM"]
  template_body    = file("${path.module}/baseline.yaml")

  parameters = {
    OrganizationName    = var.organization_name
    DeploymentAccountId = data.aws_caller_identity.current.account_id
    ConfigBucketName    = local.config_bucket_name
    LogArchiveAccountId = local.log_archive_account_id
  }

  # an account gets the stack when it joins an OU, and keeps it when it moves to Suspended
  auto_deployment {
    enabled                          = true
    retain_stacks_on_account_removal = true
  }

  # a bad template stops after a few accounts
  operation_preferences {
    max_concurrent_percentage    = 25
    failure_tolerance_percentage = 5
  }

  lifecycle {
    ignore_changes = [administration_role_arn]
  }
}

# the Config bucket, the alerts and the aggregator, in the log archive account only
resource "aws_cloudformation_stack_set" "log_archive" {
  name             = "${var.organization_name}-log-archive"
  description      = "Bucket, alerts and one view for the AWS Config results"
  permission_model = "SERVICE_MANAGED"
  call_as          = "DELEGATED_ADMIN"
  capabilities     = ["CAPABILITY_NAMED_IAM"]
  template_body    = file("${path.module}/log-archive.yaml")

  parameters = {
    BucketName             = local.config_bucket_name
    OrganizationId         = data.aws_organizations_organization.this.id
    OrganizationName       = var.organization_name
    AlertEmail             = var.alert_email
    OrganizationAggregator = tostring(var.config_aggregator)
  }

  auto_deployment {
    enabled = false
  }

  lifecycle {
    ignore_changes = [administration_role_arn]
  }
}

resource "aws_cloudformation_stack_set_instance" "log_archive" {
  stack_set_name = aws_cloudformation_stack_set.log_archive.name
  call_as        = "DELEGATED_ADMIN"

  deployment_targets {
    organizational_unit_ids = [local.ou_ids[var.log_archive.ou]]
    accounts                = [local.log_archive_account_id]
    account_filter_type     = "INTERSECTION"
  }
}

# an OU covers the OUs under it
resource "aws_cloudformation_stack_set_instance" "ou" {
  for_each = toset(var.target_ous)

  # the delivery channel fails without the bucket
  depends_on = [aws_cloudformation_stack_set_instance.log_archive]

  stack_set_name = aws_cloudformation_stack_set.baseline.name
  call_as        = "DELEGATED_ADMIN"

  deployment_targets {
    organizational_unit_ids = [local.ou_ids[each.value]]
  }

  operation_preferences {
    max_concurrent_percentage    = 25
    failure_tolerance_percentage = 5
  }
}
