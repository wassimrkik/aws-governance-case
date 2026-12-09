# one trail for every account and region, owned by the management account

data "aws_organizations_organization" "this" {}

# needs aws organizations enable-aws-service-access --service-principal cloudtrail.amazonaws.com first
resource "aws_cloudtrail" "organization" {
  name           = local.trail_name
  s3_bucket_name = local.trail_bucket_name

  is_organization_trail         = true
  is_multi_region_trail         = true
  include_global_service_events = true
  enable_log_file_validation    = true

  lifecycle {
    prevent_destroy = true
  }
}
