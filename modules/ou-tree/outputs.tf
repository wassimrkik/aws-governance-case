output "ou_ids" {
  description = "OU path => OU ID"
  value = {
    for path, ou in merge(
      aws_organizations_organizational_unit.level1,
      aws_organizations_organizational_unit.level2,
      aws_organizations_organizational_unit.level3,
    ) : path => ou.id
  }
}
