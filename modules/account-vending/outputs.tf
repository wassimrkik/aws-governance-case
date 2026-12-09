output "account_ids" {
  description = "Account key => account ID"
  value       = { for k, a in aws_organizations_account.this : k => a.id }
}
