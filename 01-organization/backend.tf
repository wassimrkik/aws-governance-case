# local state until the bootstrap is done, then:
#
# terraform {
#   backend "s3" {
#     key          = "organization/terraform.tfstate"
#     region       = "eu-west-1"
#     encrypt      = true
#     use_lockfile = true
#   }
# }
