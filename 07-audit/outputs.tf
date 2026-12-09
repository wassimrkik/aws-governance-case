output "trail_arn" {
  value = aws_cloudtrail.organization.arn
}

output "trail_bucket" {
  value = local.trail_bucket_name
}
