locals {
  default_tags = {
    Organization = var.organization_name
    ManagedBy    = "terraform"
    Layer        = "bootstrap"
  }
}

# only used by the aws_iam_policy_document data sources
provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile
}

provider "aws" {
  alias   = "management"
  region  = var.aws_region
  profile = var.aws_profile

  dynamic "assume_role" {
    for_each = var.assume_role_arn == null ? [] : [var.assume_role_arn]
    content {
      role_arn = assume_role.value
    }
  }

  default_tags {
    tags = local.default_tags
  }
}

provider "aws" {
  alias   = "deployment"
  region  = var.aws_region
  profile = var.aws_profile

  assume_role {
    role_arn     = "arn:aws:iam::${var.deployment_account_id}:role/${var.member_role_name}"
    session_name = "terraform-bootstrap"
  }

  default_tags {
    tags = local.default_tags
  }
}

provider "aws" {
  alias   = "log_archive"
  region  = var.aws_region
  profile = var.aws_profile

  assume_role {
    role_arn     = "arn:aws:iam::${local.log_archive_account_id}:role/${var.member_role_name}"
    session_name = "terraform-bootstrap"
  }

  default_tags {
    tags = local.default_tags
  }
}
