output "stack_set" {
  value = aws_cloudformation_stack_set.baseline.name
}

output "target_ous" {
  value = var.target_ous
}
