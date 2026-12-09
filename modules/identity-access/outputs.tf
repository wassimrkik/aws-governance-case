output "permission_set_arns" {
  value = { for name, ps in aws_ssoadmin_permission_set.this : name => ps.arn }
}

output "assignments" {
  description = "group|permission set|account"
  value       = sort(keys(aws_ssoadmin_account_assignment.this))
}
