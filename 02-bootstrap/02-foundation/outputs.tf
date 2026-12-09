output "state_bucket" {
  value = aws_s3_bucket.state.bucket
}

output "state_kms_key_arn" {
  value = aws_kms_key.state.arn
}

output "pipeline_plan_role_arn" {
  value = aws_iam_role.pipeline_plan.arn
}

output "pipeline_apply_role_arn" {
  value = aws_iam_role.pipeline_apply.arn
}

output "governance_plan_role_arn" {
  value = aws_iam_role.governance_plan.arn
}

output "governance_apply_role_arn" {
  value = aws_iam_role.governance_apply.arn
}

output "trail_bucket" {
  value = aws_s3_bucket.trail.bucket
}
