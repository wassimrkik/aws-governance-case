output "policies" {
  value = { for p in aws_organizations_policy.scp : p.name => p.id }
}

output "attachments" {
  value = var.attachments
}
