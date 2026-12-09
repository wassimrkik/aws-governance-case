output "account_ids" {
  value = module.accounts.account_ids
}

output "available_ous" {
  value = sort(keys(local.ou_ids))
}
