provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile

  default_tags {
    tags = {
      Organization = var.organization_name
      ManagedBy    = "terraform"
      Layer        = "bootstrap"
    }
  }
}
