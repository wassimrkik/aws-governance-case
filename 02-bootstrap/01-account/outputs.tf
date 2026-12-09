output "deployment_account_id" {
  value = aws_organizations_account.deployment.id
}

output "security_account_ids" {
  value = { for name, a in aws_organizations_account.security : name => a.id }
}
