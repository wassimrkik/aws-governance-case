provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile

  # the pipeline roles are already in the deployment account
  dynamic "assume_role" {
    for_each = var.deployment_role_arn == null ? [] : [var.deployment_role_arn]
    content {
      role_arn = assume_role.value
    }
  }

  default_tags {
    tags = local.common_tags
  }
}
