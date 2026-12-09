output "policies" {
  value = { for p in aws_organizations_policy.scp : p.name => p.id }
}

output "active_exceptions" {
  value = local.active_exceptions
}

output "attachments" {
  value = var.attachments
}
