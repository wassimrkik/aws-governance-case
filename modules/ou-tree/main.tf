# no recursion in terraform, so one resource per level (3 for now, AWS allows 5)

locals {
  ous = {
    for p in var.organizational_units : p => {
      name   = basename(p)
      parent = dirname(p)
      depth  = length(split("/", p))
    }
  }
}

resource "aws_organizations_organizational_unit" "level1" {
  for_each = { for p, ou in local.ous : p => ou if ou.depth == 1 }

  name      = each.value.name
  parent_id = var.parent_id
  tags      = merge(var.tags, { OUPath = each.key })
}

resource "aws_organizations_organizational_unit" "level2" {
  for_each = { for p, ou in local.ous : p => ou if ou.depth == 2 }

  name      = each.value.name
  parent_id = aws_organizations_organizational_unit.level1[each.value.parent].id
  tags      = merge(var.tags, { OUPath = each.key })
}

resource "aws_organizations_organizational_unit" "level3" {
  for_each = { for p, ou in local.ous : p => ou if ou.depth == 3 }

  name      = each.value.name
  parent_id = aws_organizations_organizational_unit.level2[each.value.parent].id
  tags      = merge(var.tags, { OUPath = each.key })
}
