terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.0"
    }
  }
}

provider "azurerm" {
  features {}

  
}

data "azurerm_resource_group" "helplink" {
  name = "rg-helplink"
}