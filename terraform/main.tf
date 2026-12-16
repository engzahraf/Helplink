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

  subscription_id = "72d08157-4a82-4351-9e1a-c32f18e00d5b"
}

data "azurerm_resource_group" "helplink" {
  name = "rg-helplink"
}