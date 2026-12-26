# Local backend keeps the demo self-contained. For shared environments, replace
# this block with an azurerm backend that uses OIDC (no storage account keys).
#
# terraform {
#   backend "azurerm" {
#     resource_group_name  = "rg-tfstate-demo"
#     storage_account_name = "sttfstatedemo"
#     container_name       = "tfstate"
#     key                  = "azure-dev.tfstate"
#     use_oidc             = true
#   }
# }
